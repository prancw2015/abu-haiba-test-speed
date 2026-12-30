import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/models/wifi_telemetry.dart';

class DeviceNetworkService {
  DeviceNetworkService({
    http.Client? httpClient,
    Connectivity? connectivity,
    NetworkInfo? networkInfo,
    MethodChannel? channel,
  })  : _httpClient = httpClient ?? http.Client(),
        _connectivity = connectivity ?? Connectivity(),
        _networkInfo = networkInfo ?? NetworkInfo(),
        _channel =
            channel ?? const MethodChannel('com.abuhaiba.testspeed/device_network');

  final http.Client _httpClient;
  final Connectivity _connectivity;
  final NetworkInfo _networkInfo;
  final MethodChannel _channel;

  Future<bool> requestWifiPermissions() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final statuses = await [
        Permission.locationWhenInUse,
        if (Platform.isAndroid) Permission.nearbyWifiDevices,
      ].request();
      final locGranted =
          statuses[Permission.locationWhenInUse]?.isGranted ?? false;
      final nearbyGranted =
          statuses[Permission.nearbyWifiDevices]?.isGranted ?? false;
      return locGranted || nearbyGranted;
    }
    return true;
  }

  Future<WifiTelemetry> collectTelemetry({bool includePublicLookup = true}) async {
    String connectionType = 'unknown';
    try {
      final results = await _connectivity.checkConnectivity();
      if (results.contains(ConnectivityResult.wifi)) {
        connectionType = 'wifi';
      } else if (results.contains(ConnectivityResult.ethernet)) {
        connectionType = 'ethernet';
      } else if (results.contains(ConnectivityResult.mobile)) {
        connectionType = 'cellular';
      } else if (results.contains(ConnectivityResult.vpn)) {
        connectionType = 'vpn';
      } else if (results.contains(ConnectivityResult.none)) {
        connectionType = 'none';
      }
    } catch (_) {}

    Map<String, dynamic> nativeMap = const {};
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getWifiDetails');
      if (raw != null) {
        nativeMap = raw;
      }
    } catch (_) {}

    String? ssid = nativeMap['ssid'] as String?;
    String? bssid = nativeMap['bssid'] as String?;
    String? localIp = nativeMap['localIp'] as String?;
    String? gatewayIp = nativeMap['gatewayIp'] as String?;
    String? subnetMask = nativeMap['subnetMask'] as String?;

    if (connectionType == 'wifi') {
      try {
        ssid ??= await _networkInfo.getWifiName();
        bssid ??= await _networkInfo.getWifiBSSID();
        localIp ??= await _networkInfo.getWifiIP();
        gatewayIp ??= await _networkInfo.getWifiGatewayIP();
        subnetMask ??= await _networkInfo.getWifiSubmask();
      } catch (_) {}
    }

    if (ssid != null) {
      ssid = ssid.replaceAll('"', '').trim();
      if (ssid == '<unknown ssid>' || ssid.isEmpty) {
        ssid = null;
      }
    }

    final dnsRaw = nativeMap['dnsServers'];
    final dnsServers = dnsRaw is List
        ? dnsRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];

    final freq = (nativeMap['frequencyMhz'] as num?)?.toInt();
    final band = (nativeMap['band'] as String?) ?? _bandFromFrequency(freq);
    final channel =
        (nativeMap['channel'] as num?)?.toInt() ?? _channelFromFrequency(freq);
    final rssi = (nativeMap['rssiDbm'] as num?)?.toInt();
    final signalPct = (nativeMap['signalPercent'] as num?)?.toInt() ??
        (rssi != null ? rssiToPercent(rssi) : null);

    var telemetry = WifiTelemetry(
      connectionType: (nativeMap['connectionType'] as String?) ?? connectionType,
      ssid: ssid,
      bssid: bssid,
      rssiDbm: rssi,
      signalPercent: signalPct,
      frequencyMhz: freq,
      band: band,
      channel: channel,
      linkSpeedMbps: (nativeMap['linkSpeedMbps'] as num?)?.toInt(),
      rxLinkSpeedMbps: (nativeMap['rxLinkSpeedMbps'] as num?)?.toInt(),
      txLinkSpeedMbps: (nativeMap['txLinkSpeedMbps'] as num?)?.toInt(),
      wifiStandard: nativeMap['wifiStandard'] as String?,
      localIp: localIp,
      gatewayIp: gatewayIp,
      subnetMask: subnetMask,
      dnsServers: dnsServers,
      isMetered: nativeMap['isMetered'] as bool? ?? (connectionType == 'cellular'),
      permissionGranted: nativeMap['permissionGranted'] as bool? ?? true,
      platformNote: nativeMap['platformNote'] as String?,
    );

    if (includePublicLookup && telemetry.isConnected) {
      final meta = await _fetchPublicIpMetadata();
      if (meta != null) {
        telemetry = telemetry.copyWith(
          publicIp: meta.ip,
          ispName: meta.isp,
          city: meta.city,
          country: meta.country,
        );
      }
    }

    return telemetry;
  }

  Future<Map<String, String>> getNativeArpTable() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getArpTable');
      if (raw == null) return const {};
      return raw.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return const {};
    }
  }

  Future<_PublicMeta?> _fetchPublicIpMetadata() async {
    try {
      final resp = await _httpClient
          .get(Uri.parse('https://speed.cloudflare.com/meta'))
          .timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        return _PublicMeta(
          ip: json['clientIp'] as String?,
          isp: json['asOrganization'] as String?,
          city: json['city'] as String?,
          country: json['country'] as String?,
        );
      }
    } catch (_) {}

    try {
      final resp = await _httpClient
          .get(Uri.parse('https://ipwho.is/'))
          .timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final conn = json['connection'] as Map<String, dynamic>?;
        return _PublicMeta(
          ip: json['ip'] as String?,
          isp: (conn?['isp'] as String?) ?? (conn?['org'] as String?),
          city: json['city'] as String?,
          country: json['country_code'] as String?,
        );
      }
    } catch (_) {}

    return null;
  }

  static int rssiToPercent(int rssiDbm) {
    if (rssiDbm >= -50) return 100;
    if (rssiDbm <= -100) return 0;
    return ((rssiDbm + 100) * 2).clamp(0, 100);
  }

  static String? _bandFromFrequency(int? freqMhz) {
    if (freqMhz == null) return null;
    if (freqMhz >= 2400 && freqMhz <= 2500) return '2.4 GHz';
    if (freqMhz >= 5000 && freqMhz <= 5900) return '5 GHz';
    if (freqMhz > 5900) return '6 GHz';
    return null;
  }

  static int? _channelFromFrequency(int? freqMhz) {
    if (freqMhz == null) return null;
    if (freqMhz == 2484) return 14;
    if (freqMhz >= 2412 && freqMhz <= 2472) {
      return ((freqMhz - 2412) ~/ 5) + 1;
    }
    if (freqMhz >= 5180 && freqMhz <= 5885) {
      return (freqMhz - 5000) ~/ 5;
    }
    return null;
  }
}

class _PublicMeta {
  const _PublicMeta({this.ip, this.isp, this.city, this.country});
  final String? ip;
  final String? isp;
  final String? city;
  final String? country;
}
