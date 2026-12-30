import 'dart:async';
import 'dart:io';

import '../../domain/models/diagnostic_models.dart';
import 'device_network_service.dart';

class LanScannerService {
  LanScannerService({required this._networkService});

  final DeviceNetworkService _networkService;

  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
  }

  static const _probePorts = [80, 443, 62078, 5555, 8008, 9100, 445, 22, 554, 53];

  static const _ouiVendors = {
    '00:1A:2B': 'Ayecom',
    'F4:F5:D8': 'Google',
    '54:60:09': 'Google Nest',
    'D4:F5:47': 'Google',
    'B8:27:EB': 'Raspberry Pi',
    'DC:A6:32': 'Raspberry Pi',
    '3C:22:FB': 'Apple',
    'A4:83:E7': 'Apple',
    'F0:18:98': 'Apple',
    '28:6A:BA': 'Apple',
    'C8:69:CD': 'Apple',
    'FC:EC:DA': 'Ubiquiti',
    '78:8A:20': 'Ubiquiti',
    '50:C7:BF': 'TP-Link',
    '98:DA:C4': 'TP-Link',
    'AC:84:C6': 'TP-Link',
    'E8:48:B8': 'TP-Link',
    '00:1E:C9': 'Dell',
    '24:6E:96': 'Dell',
    '28:F1:0E': 'Dell',
    '48:5D:60': 'AzureWave',
    '64:16:66': 'Nest',
    'B4:E6:2D': 'Espressif IoT',
    '24:0A:C4': 'Espressif IoT',
    '30:AE:A4': 'Espressif IoT',
    '84:CC:A8': 'Espressif IoT',
    '00:E0:4C': 'Realtek',
    '58:EF:68': 'Linksys',
    'C0:56:27': 'Belkin',
    '00:17:88': 'Philips Hue',
    '70:B3:D5': 'IEEE Reg',
    '94:9F:3E': 'Sonos',
    '00:0C:29': 'VMware',
    '44:D9:E7': 'Ubiquiti',
    'AC:22:0B': 'ASUS',
    '04:D4:C4': 'ASUS',
    '30:5A:3A': 'ASUS',
    '00:11:32': 'Synology',
    'D8:07:B6': 'TP-Link',
    'C0:25:E9': 'TP-Link',
    '88:71:B1': 'ZTE',
    '00:1E:10': 'Huawei',
    '48:46:FB': 'Huawei',
    '00:E0:FC': 'Huawei',
    '64:B4:73': 'Xiaomi',
    '78:11:DC': 'Xiaomi',
    '28:6C:07': 'Xiaomi',
    '8C:BE:BE': 'Xiaomi',
    '38:2C:4A': 'Samsung',
    '50:01:BB': 'Samsung',
    'CC:07:AB': 'Samsung',
    'BC:72:B1': 'Samsung',
  };

  Stream<({double progress, List<LanDevice> devices})> scanSubnet({
    String? localIp,
    String? gatewayIp,
  }) async* {
    _cancelled = false;
    final baseIp = _extractPrefix(localIp ?? gatewayIp);
    if (baseIp == null) {
      yield (progress: 1.0, devices: const []);
      return;
    }

    final arpMap = await _networkService.getNativeArpTable();
    final found = <String, LanDevice>{};

    // Always inspect self and gateway first
    if (localIp != null && localIp.isNotEmpty) {
      found[localIp] = LanDevice(
        ip: localIp,
        mac: arpMap[localIp],
        vendor: _lookupVendor(arpMap[localIp]),
        hostname: 'This Device',
        deviceType: LanDeviceType.phone,
        isCurrentDevice: true,
        isGateway: localIp == gatewayIp,
        latencyMs: 0.2,
      );
    }

    const batchSize = 28;
    final hosts = List.generate(254, (i) => '$baseIp.${i + 1}');

    for (var offset = 0; offset < hosts.length; offset += batchSize) {
      if (_cancelled) break;
      final end =
          (offset + batchSize < hosts.length) ? offset + batchSize : hosts.length;
      final batch = hosts.sublist(offset, end);

      final batchResults = await Future.wait(
        batch.map(
          (ip) => _probeHost(
            ip: ip,
            arpMac: arpMap[ip],
            isGateway: ip == gatewayIp,
            isCurrentDevice: ip == localIp,
          ),
        ),
      );

      for (final dev in batchResults) {
        if (dev != null) {
          found[dev.ip] = dev;
        }
      }

      final sorted = _sortDevices(found.values.toList());
      yield (progress: end / hosts.length, devices: sorted);
    }

    // Add any ARP entries that didn't respond to TCP probes
    for (final entry in arpMap.entries) {
      if (!found.containsKey(entry.key) &&
          entry.value != '00:00:00:00:00:00' &&
          entry.key.startsWith(baseIp)) {
        found[entry.key] = LanDevice(
          ip: entry.key,
          mac: entry.value,
          vendor: _lookupVendor(entry.value),
          deviceType: entry.key == gatewayIp
              ? LanDeviceType.router
              : LanDeviceType.unknown,
          isGateway: entry.key == gatewayIp,
          isCurrentDevice: entry.key == localIp,
        );
      }
    }

    yield (progress: 1.0, devices: _sortDevices(found.values.toList()));
  }

  Future<LanDevice?> _probeHost({
    required String ip,
    required String? arpMac,
    required bool isGateway,
    required bool isCurrentDevice,
  }) async {
    if (isCurrentDevice) {
      return LanDevice(
        ip: ip,
        mac: arpMac,
        vendor: _lookupVendor(arpMac),
        hostname: 'This Device',
        deviceType: LanDeviceType.phone,
        isCurrentDevice: true,
        isGateway: isGateway,
        latencyMs: 0.2,
      );
    }

    final openPorts = <int>[];
    double? bestLatencyMs;
    var reachedOrRefused = false;

    // Fast parallel probe across representative device ports
    final portsToProbe =
        isGateway ? const [80, 443, 53] : _probePorts.take(6).toList();

    await Future.wait(
      portsToProbe.map((port) async {
        Socket? sock;
        final sw = Stopwatch()..start();
        try {
          sock = await Socket.connect(
            ip,
            port,
            timeout: const Duration(milliseconds: 240),
          );
          sw.stop();
          reachedOrRefused = true;
          openPorts.add(port);
          final ms = sw.elapsedMicroseconds / 1000.0;
          if (bestLatencyMs == null || ms < bestLatencyMs!) {
            bestLatencyMs = ms;
          }
        } on SocketException catch (e) {
          sw.stop();
          // Connection refused (ECONNREFUSED) proves the host IP is alive on LAN!
          final msg = e.osError?.message.toLowerCase() ?? '';
          if (e.osError?.errorCode == 111 ||
              e.osError?.errorCode == 61 ||
              msg.contains('refused')) {
            reachedOrRefused = true;
            final ms = sw.elapsedMicroseconds / 1000.0;
            if (bestLatencyMs == null || ms < bestLatencyMs!) {
              bestLatencyMs = ms;
            }
          }
        } catch (_) {
        } finally {
          sock?.destroy();
        }
      }),
    );

    if (!reachedOrRefused && arpMac == null && !isGateway) {
      return null;
    }

    String? hostname;
    try {
      final rev = await InternetAddress(ip)
          .reverse()
          .timeout(const Duration(milliseconds: 250));
      if (rev.host != ip) hostname = rev.host;
    } catch (_) {}

    final vendor = _lookupVendor(arpMac);
    final type = _classifyDevice(
      isGateway: isGateway,
      openPorts: openPorts,
      hostname: hostname,
      vendor: vendor,
    );

    return LanDevice(
      ip: ip,
      mac: arpMac,
      hostname: hostname,
      vendor: vendor,
      deviceType: type,
      openPorts: openPorts..sort(),
      latencyMs: bestLatencyMs != null
          ? (bestLatencyMs! * 10).round() / 10.0
          : null,
      isGateway: isGateway,
      isCurrentDevice: false,
    );
  }

  LanDeviceType _classifyDevice({
    required bool isGateway,
    required List<int> openPorts,
    String? hostname,
    String? vendor,
  }) {
    if (isGateway) return LanDeviceType.router;
    if (openPorts.contains(9100)) return LanDeviceType.printer;
    if (openPorts.contains(8008) || openPorts.contains(554)) {
      return LanDeviceType.tv;
    }
    if (openPorts.contains(62078) || openPorts.contains(5555)) {
      return LanDeviceType.phone;
    }
    if (openPorts.contains(445) || openPorts.contains(22)) {
      return LanDeviceType.computer;
    }
    final combined = '${hostname ?? ''} ${vendor ?? ''}'.toLowerCase();
    if (combined.contains('apple') ||
        combined.contains('iphone') ||
        combined.contains('samsung') ||
        combined.contains('xiaomi')) {
      return LanDeviceType.phone;
    }
    if (combined.contains('espressif') ||
        combined.contains('nest') ||
        combined.contains('hue')) {
      return LanDeviceType.iot;
    }
    if (combined.contains('dell') ||
        combined.contains('macbook') ||
        combined.contains('synology')) {
      return LanDeviceType.computer;
    }
    return LanDeviceType.unknown;
  }

  String? _lookupVendor(String? mac) {
    if (mac == null || mac.length < 8) return null;
    final prefix = mac.toUpperCase().substring(0, 8);
    return _ouiVendors[prefix];
  }

  String? _extractPrefix(String? ip) {
    if (ip == null) return null;
    final parts = ip.split('.');
    if (parts.length != 4) return null;
    return '${parts[0]}.${parts[1]}.${parts[2]}';
  }

  List<LanDevice> _sortDevices(List<LanDevice> list) {
    list.sort((a, b) {
      if (a.isGateway && !b.isGateway) return -1;
      if (!a.isGateway && b.isGateway) return 1;
      if (a.isCurrentDevice && !b.isCurrentDevice) return -1;
      if (!a.isCurrentDevice && b.isCurrentDevice) return 1;
      final aLast = int.tryParse(a.ip.split('.').last) ?? 0;
      final bLast = int.tryParse(b.ip.split('.').last) ?? 0;
      return aLast.compareTo(bLast);
    });
    return list;
  }
}
