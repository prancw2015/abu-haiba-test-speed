import 'test_mode.dart';

class DnsBenchmarkResult {
  const DnsBenchmarkResult({
    required this.providerName,
    required this.ipAddress,
    this.latencyMs,
    required this.success,
    this.isSystemDns = false,
    this.error,
  });

  final String providerName;
  final String ipAddress;
  final double? latencyMs;
  final bool success;
  final bool isSystemDns;
  final String? error;
}

class GameServerPingResult {
  const GameServerPingResult({
    required this.name,
    required this.region,
    required this.host,
    required this.port,
    this.latencyMs,
    this.jitterMs,
    required this.reachable,
  });

  final String name;
  final String region;
  final String host;
  final int port;
  final double? latencyMs;
  final double? jitterMs;
  final bool reachable;
}

class StabilityProbePoint {
  const StabilityProbePoint({
    required this.index,
    required this.timestamp,
    this.latencyMs,
    required this.timedOut,
    required this.isSpike,
  });

  final int index;
  final DateTime timestamp;
  final double? latencyMs;
  final bool timedOut;
  final bool isSpike;
}

class StabilitySessionReport {
  const StabilitySessionReport({
    required this.samples,
    required this.sentCount,
    required this.receivedCount,
    required this.packetLossPercent,
    required this.minMs,
    required this.p50Ms,
    required this.p95Ms,
    required this.p99Ms,
    required this.jitterMs,
    required this.microDropsCount,
    required this.durationSeconds,
  });

  final List<StabilityProbePoint> samples;
  final int sentCount;
  final int receivedCount;
  final double packetLossPercent;
  final double minMs;
  final double p50Ms;
  final double p95Ms;
  final double p99Ms;
  final double jitterMs;
  final int microDropsCount;
  final double durationSeconds;
}

enum LanDeviceType {
  router,
  phone,
  computer,
  tv,
  printer,
  iot,
  unknown,
}

class LanDevice {
  const LanDevice({
    required this.ip,
    this.mac,
    this.hostname,
    this.vendor,
    required this.deviceType,
    this.openPorts = const [],
    this.latencyMs,
    this.isGateway = false,
    this.isCurrentDevice = false,
  });

  final String ip;
  final String? mac;
  final String? hostname;
  final String? vendor;
  final LanDeviceType deviceType;
  final List<int> openPorts;
  final double? latencyMs;
  final bool isGateway;
  final bool isCurrentDevice;
}

class ScheduleConfig {
  const ScheduleConfig({
    this.enabled = false,
    this.intervalHours = 6,
    this.wifiOnly = true,
    this.ecoModeOnly = true,
    this.ecoCapMb = 10,
    this.quietHoursEnabled = false,
    this.quietStartHour = 1,
    this.quietEndHour = 7,
    this.lastRunAt,
  });

  final bool enabled;
  final int intervalHours;
  final bool wifiOnly;
  final bool ecoModeOnly;
  final int ecoCapMb;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietEndHour;
  final DateTime? lastRunAt;

  ScheduleConfig copyWith({
    bool? enabled,
    int? intervalHours,
    bool? wifiOnly,
    bool? ecoModeOnly,
    int? ecoCapMb,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietEndHour,
    DateTime? lastRunAt,
  }) {
    return ScheduleConfig(
      enabled: enabled ?? this.enabled,
      intervalHours: intervalHours ?? this.intervalHours,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      ecoModeOnly: ecoModeOnly ?? this.ecoModeOnly,
      ecoCapMb: ecoCapMb ?? this.ecoCapMb,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      lastRunAt: lastRunAt ?? this.lastRunAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'intervalHours': intervalHours,
      'wifiOnly': wifiOnly,
      'ecoModeOnly': ecoModeOnly,
      'ecoCapMb': ecoCapMb,
      'quietHoursEnabled': quietHoursEnabled,
      'quietStartHour': quietStartHour,
      'quietEndHour': quietEndHour,
      'lastRunAt': lastRunAt?.toIso8601String(),
    };
  }

  factory ScheduleConfig.fromJson(Map<String, dynamic> json) {
    return ScheduleConfig(
      enabled: json['enabled'] as bool? ?? false,
      intervalHours: (json['intervalHours'] as num?)?.toInt() ?? 6,
      wifiOnly: json['wifiOnly'] as bool? ?? true,
      ecoModeOnly: json['ecoModeOnly'] as bool? ?? true,
      ecoCapMb: (json['ecoCapMb'] as num?)?.toInt() ?? 10,
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? false,
      quietStartHour: (json['quietStartHour'] as num?)?.toInt() ?? 1,
      quietEndHour: (json['quietEndHour'] as num?)?.toInt() ?? 7,
      lastRunAt: DateTime.tryParse(json['lastRunAt'] as String? ?? ''),
    );
  }
}

class SpeedServerNode {
  const SpeedServerNode({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.host,
    required this.downloadBaseUrl,
    required this.uploadUrl,
    required this.pingUrl,
    this.isCustom = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String host;
  final String downloadBaseUrl;
  final String uploadUrl;
  final String pingUrl;
  final bool isCustom;

  String name(bool isArabic) => isArabic ? nameAr : nameEn;
}

class AppSettings {
  static const String defaultCloudBackendUrl =
      'https://abu-haiba-speed-backend-jar5aeenfa-ey.a.run.app';

  const AppSettings({
    this.localeCode = 'ar',
    this.themeMode = 'dark',
    this.ecoCapMb = 15,
    this.selectedServerId = 'cloudflare_edge',
    this.customServerBaseUrl = '',
    this.cloudSyncEnabled = true,
    this.cloudBackendUrl = defaultCloudBackendUrl,
  });

  final String localeCode;
  final String themeMode; // dark, light, system
  final int ecoCapMb;
  final String selectedServerId;
  final String customServerBaseUrl;
  final bool cloudSyncEnabled;
  final String cloudBackendUrl;

  AppSettings copyWith({
    String? localeCode,
    String? themeMode,
    int? ecoCapMb,
    String? selectedServerId,
    String? customServerBaseUrl,
    bool? cloudSyncEnabled,
    String? cloudBackendUrl,
  }) {
    return AppSettings(
      localeCode: localeCode ?? this.localeCode,
      themeMode: themeMode ?? this.themeMode,
      ecoCapMb: ecoCapMb ?? this.ecoCapMb,
      selectedServerId: selectedServerId ?? this.selectedServerId,
      customServerBaseUrl: customServerBaseUrl ?? this.customServerBaseUrl,
      cloudSyncEnabled: cloudSyncEnabled ?? this.cloudSyncEnabled,
      cloudBackendUrl: cloudBackendUrl ?? this.cloudBackendUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'localeCode': localeCode,
      'themeMode': themeMode,
      'ecoCapMb': ecoCapMb,
      'selectedServerId': selectedServerId,
      'customServerBaseUrl': customServerBaseUrl,
      'cloudSyncEnabled': cloudSyncEnabled,
      'cloudBackendUrl': cloudBackendUrl,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final savedUrl = json['cloudBackendUrl'] as String?;
    return AppSettings(
      localeCode: json['localeCode'] as String? ?? 'ar',
      themeMode: json['themeMode'] as String? ?? 'dark',
      ecoCapMb: (json['ecoCapMb'] as num?)?.toInt() ?? 15,
      selectedServerId:
          json['selectedServerId'] as String? ?? 'cloudflare_edge',
      customServerBaseUrl: json['customServerBaseUrl'] as String? ?? '',
      cloudSyncEnabled: json['cloudSyncEnabled'] as bool? ?? true,
      cloudBackendUrl: (savedUrl != null && savedUrl.trim().isNotEmpty)
          ? savedUrl
          : defaultCloudBackendUrl,
    );
  }
}

class TimeBucketAggregateStats {
  const TimeBucketAggregateStats({
    required this.bucket,
    required this.testCount,
    required this.avgDownloadMbps,
    required this.avgUploadMbps,
    required this.avgPingMs,
    required this.avgJitterMs,
  });

  final TimeBucket bucket;
  final int testCount;
  final double avgDownloadMbps;
  final double avgUploadMbps;
  final double avgPingMs;
  final double avgJitterMs;
}

class IspAggregateStats {
  const IspAggregateStats({
    required this.ispName,
    required this.testCount,
    required this.avgDownloadMbps,
    required this.avgUploadMbps,
    required this.avgPingMs,
    required this.avgBufferbloatDeltaMs,
    this.isCommunityData = false,
  });

  final String ispName;
  final int testCount;
  final double avgDownloadMbps;
  final double avgUploadMbps;
  final double avgPingMs;
  final double avgBufferbloatDeltaMs;
  final bool isCommunityData;

  factory IspAggregateStats.fromJson(Map<String, dynamic> json) {
    return IspAggregateStats(
      ispName: json['ispName'] as String? ?? 'Unknown ISP',
      testCount: (json['testCount'] as num?)?.toInt() ?? 0,
      avgDownloadMbps: (json['avgDownloadMbps'] as num?)?.toDouble() ?? 0,
      avgUploadMbps: (json['avgUploadMbps'] as num?)?.toDouble() ?? 0,
      avgPingMs: (json['avgPingMs'] as num?)?.toDouble() ?? 0,
      avgBufferbloatDeltaMs:
          (json['avgBufferbloatDeltaMs'] as num?)?.toDouble() ?? 0,
      isCommunityData: json['isCommunityData'] as bool? ?? true,
    );
  }
}
