class WifiTelemetry {
  const WifiTelemetry({
    required this.connectionType,
    this.ssid,
    this.bssid,
    this.rssiDbm,
    this.signalPercent,
    this.frequencyMhz,
    this.band,
    this.channel,
    this.linkSpeedMbps,
    this.rxLinkSpeedMbps,
    this.txLinkSpeedMbps,
    this.wifiStandard,
    this.localIp,
    this.gatewayIp,
    this.subnetMask,
    this.dnsServers = const [],
    this.publicIp,
    this.ispName,
    this.city,
    this.country,
    this.supportsIpv6 = false,
    this.isMetered = false,
    this.permissionGranted = true,
    this.platformNote,
  });

  final String connectionType; // wifi, cellular, ethernet, vpn, none, unknown
  final String? ssid;
  final String? bssid;
  final int? rssiDbm;
  final int? signalPercent;
  final int? frequencyMhz;
  final String? band; // 2.4 GHz, 5 GHz, 6 GHz
  final int? channel;
  final int? linkSpeedMbps;
  final int? rxLinkSpeedMbps;
  final int? txLinkSpeedMbps;
  final String? wifiStandard;
  final String? localIp;
  final String? gatewayIp;
  final String? subnetMask;
  final List<String> dnsServers;
  final String? publicIp;
  final String? ispName;
  final String? city;
  final String? country;
  final bool supportsIpv6;
  final bool isMetered;
  final bool permissionGranted;
  final String? platformNote;

  bool get isWifi => connectionType == 'wifi';
  bool get isCellular => connectionType == 'cellular';
  bool get isConnected => connectionType != 'none';

  String get displayNetworkLabel {
    if (isWifi && ssid != null && ssid!.isNotEmpty && ssid != '<unknown ssid>') {
      return ssid!;
    }
    if (ispName != null && ispName!.isNotEmpty) {
      return ispName!;
    }
    return connectionType.toUpperCase();
  }

  WifiTelemetry copyWith({
    String? connectionType,
    String? ssid,
    String? bssid,
    int? rssiDbm,
    int? signalPercent,
    int? frequencyMhz,
    String? band,
    int? channel,
    int? linkSpeedMbps,
    int? rxLinkSpeedMbps,
    int? txLinkSpeedMbps,
    String? wifiStandard,
    String? localIp,
    String? gatewayIp,
    String? subnetMask,
    List<String>? dnsServers,
    String? publicIp,
    String? ispName,
    String? city,
    String? country,
    bool? supportsIpv6,
    bool? isMetered,
    bool? permissionGranted,
    String? platformNote,
  }) {
    return WifiTelemetry(
      connectionType: connectionType ?? this.connectionType,
      ssid: ssid ?? this.ssid,
      bssid: bssid ?? this.bssid,
      rssiDbm: rssiDbm ?? this.rssiDbm,
      signalPercent: signalPercent ?? this.signalPercent,
      frequencyMhz: frequencyMhz ?? this.frequencyMhz,
      band: band ?? this.band,
      channel: channel ?? this.channel,
      linkSpeedMbps: linkSpeedMbps ?? this.linkSpeedMbps,
      rxLinkSpeedMbps: rxLinkSpeedMbps ?? this.rxLinkSpeedMbps,
      txLinkSpeedMbps: txLinkSpeedMbps ?? this.txLinkSpeedMbps,
      wifiStandard: wifiStandard ?? this.wifiStandard,
      localIp: localIp ?? this.localIp,
      gatewayIp: gatewayIp ?? this.gatewayIp,
      subnetMask: subnetMask ?? this.subnetMask,
      dnsServers: dnsServers ?? this.dnsServers,
      publicIp: publicIp ?? this.publicIp,
      ispName: ispName ?? this.ispName,
      city: city ?? this.city,
      country: country ?? this.country,
      supportsIpv6: supportsIpv6 ?? this.supportsIpv6,
      isMetered: isMetered ?? this.isMetered,
      permissionGranted: permissionGranted ?? this.permissionGranted,
      platformNote: platformNote ?? this.platformNote,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'connectionType': connectionType,
      'ssid': ssid,
      'bssid': bssid,
      'rssiDbm': rssiDbm,
      'signalPercent': signalPercent,
      'frequencyMhz': frequencyMhz,
      'band': band,
      'channel': channel,
      'linkSpeedMbps': linkSpeedMbps,
      'rxLinkSpeedMbps': rxLinkSpeedMbps,
      'txLinkSpeedMbps': txLinkSpeedMbps,
      'wifiStandard': wifiStandard,
      'localIp': localIp,
      'gatewayIp': gatewayIp,
      'subnetMask': subnetMask,
      'dnsServers': dnsServers,
      'publicIp': publicIp,
      'ispName': ispName,
      'city': city,
      'country': country,
      'supportsIpv6': supportsIpv6,
      'isMetered': isMetered,
      'permissionGranted': permissionGranted,
      'platformNote': platformNote,
    };
  }

  factory WifiTelemetry.fromJson(Map<String, dynamic> json) {
    final dnsRaw = json['dnsServers'];
    final dnsList = dnsRaw is List
        ? dnsRaw.map((e) => e.toString()).toList()
        : const <String>[];
    return WifiTelemetry(
      connectionType: json['connectionType'] as String? ?? 'unknown',
      ssid: json['ssid'] as String?,
      bssid: json['bssid'] as String?,
      rssiDbm: (json['rssiDbm'] as num?)?.toInt(),
      signalPercent: (json['signalPercent'] as num?)?.toInt(),
      frequencyMhz: (json['frequencyMhz'] as num?)?.toInt(),
      band: json['band'] as String?,
      channel: (json['channel'] as num?)?.toInt(),
      linkSpeedMbps: (json['linkSpeedMbps'] as num?)?.toInt(),
      rxLinkSpeedMbps: (json['rxLinkSpeedMbps'] as num?)?.toInt(),
      txLinkSpeedMbps: (json['txLinkSpeedMbps'] as num?)?.toInt(),
      wifiStandard: json['wifiStandard'] as String?,
      localIp: json['localIp'] as String?,
      gatewayIp: json['gatewayIp'] as String?,
      subnetMask: json['subnetMask'] as String?,
      dnsServers: dnsList,
      publicIp: json['publicIp'] as String?,
      ispName: json['ispName'] as String?,
      city: json['city'] as String?,
      country: json['country'] as String?,
      supportsIpv6: json['supportsIpv6'] as bool? ?? false,
      isMetered: json['isMetered'] as bool? ?? false,
      permissionGranted: json['permissionGranted'] as bool? ?? true,
      platformNote: json['platformNote'] as String?,
    );
  }
}
