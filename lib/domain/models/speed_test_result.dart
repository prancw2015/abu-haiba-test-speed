import 'dart:convert';

import 'bufferbloat_report.dart';
import 'experience_score.dart';
import 'network_diagnosis.dart';
import 'test_mode.dart';
import 'wifi_telemetry.dart';

class SpeedTestResult {
  const SpeedTestResult({
    required this.id,
    required this.timestamp,
    required this.mode,
    required this.serverName,
    required this.serverHost,
    required this.downloadMbps,
    required this.uploadMbps,
    required this.idlePingMs,
    required this.minPingMs,
    required this.jitterMs,
    required this.packetLossPercent,
    required this.downloadLoadedPingMs,
    required this.uploadLoadedPingMs,
    required this.bytesDownloaded,
    required this.bytesUploaded,
    required this.durationSeconds,
    required this.downloadSamples,
    required this.uploadSamples,
    required this.burstThrottlingDetected,
    required this.telemetry,
    required this.bufferbloat,
    required this.experience,
    required this.diagnosis,
    this.isScheduled = false,
    this.syncedToCloud = false,
  });

  final String id;
  final DateTime timestamp;
  final SpeedTestMode mode;
  final String serverName;
  final String serverHost;
  final double downloadMbps;
  final double uploadMbps;
  final double idlePingMs;
  final double minPingMs;
  final double jitterMs;
  final double packetLossPercent;
  final double downloadLoadedPingMs;
  final double uploadLoadedPingMs;
  final int bytesDownloaded;
  final int bytesUploaded;
  final double durationSeconds;
  final List<double> downloadSamples;
  final List<double> uploadSamples;
  final bool burstThrottlingDetected;
  final WifiTelemetry telemetry;
  final BufferbloatReport bufferbloat;
  final ExperienceScore experience;
  final NetworkDiagnosis diagnosis;
  final bool isScheduled;
  final bool syncedToCloud;

  int get totalBytesUsed => bytesDownloaded + bytesUploaded;
  double get totalMegabytesUsed => totalBytesUsed / (1024 * 1024);
  TimeBucket get timeBucket => TimeBucket.fromDateTime(timestamp);

  SpeedTestResult copyWith({
    bool? syncedToCloud,
  }) {
    return SpeedTestResult(
      id: id,
      timestamp: timestamp,
      mode: mode,
      serverName: serverName,
      serverHost: serverHost,
      downloadMbps: downloadMbps,
      uploadMbps: uploadMbps,
      idlePingMs: idlePingMs,
      minPingMs: minPingMs,
      jitterMs: jitterMs,
      packetLossPercent: packetLossPercent,
      downloadLoadedPingMs: downloadLoadedPingMs,
      uploadLoadedPingMs: uploadLoadedPingMs,
      bytesDownloaded: bytesDownloaded,
      bytesUploaded: bytesUploaded,
      durationSeconds: durationSeconds,
      downloadSamples: downloadSamples,
      uploadSamples: uploadSamples,
      burstThrottlingDetected: burstThrottlingDetected,
      telemetry: telemetry,
      bufferbloat: bufferbloat,
      experience: experience,
      diagnosis: diagnosis,
      isScheduled: isScheduled,
      syncedToCloud: syncedToCloud ?? this.syncedToCloud,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'mode': mode.name,
      'serverName': serverName,
      'serverHost': serverHost,
      'downloadMbps': downloadMbps,
      'uploadMbps': uploadMbps,
      'idlePingMs': idlePingMs,
      'minPingMs': minPingMs,
      'jitterMs': jitterMs,
      'packetLossPercent': packetLossPercent,
      'downloadLoadedPingMs': downloadLoadedPingMs,
      'uploadLoadedPingMs': uploadLoadedPingMs,
      'bytesDownloaded': bytesDownloaded,
      'bytesUploaded': bytesUploaded,
      'durationSeconds': durationSeconds,
      'downloadSamples': downloadSamples,
      'uploadSamples': uploadSamples,
      'burstThrottlingDetected': burstThrottlingDetected,
      'telemetry': telemetry.toJson(),
      'bufferbloat': bufferbloat.toJson(),
      'experience': experience.toJson(),
      'diagnosis': diagnosis.toJson(),
      'isScheduled': isScheduled,
      'syncedToCloud': syncedToCloud,
    };
  }

  factory SpeedTestResult.fromJson(Map<String, dynamic> json) {
    final dlRaw = json['downloadSamples'] as List<dynamic>? ?? const [];
    final ulRaw = json['uploadSamples'] as List<dynamic>? ?? const [];
    return SpeedTestResult(
      id: json['id'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      mode: SpeedTestMode.fromName(json['mode'] as String?),
      serverName: json['serverName'] as String? ?? 'Cloudflare Edge',
      serverHost: json['serverHost'] as String? ?? 'speed.cloudflare.com',
      downloadMbps: (json['downloadMbps'] as num?)?.toDouble() ?? 0,
      uploadMbps: (json['uploadMbps'] as num?)?.toDouble() ?? 0,
      idlePingMs: (json['idlePingMs'] as num?)?.toDouble() ?? 0,
      minPingMs: (json['minPingMs'] as num?)?.toDouble() ?? 0,
      jitterMs: (json['jitterMs'] as num?)?.toDouble() ?? 0,
      packetLossPercent: (json['packetLossPercent'] as num?)?.toDouble() ?? 0,
      downloadLoadedPingMs:
          (json['downloadLoadedPingMs'] as num?)?.toDouble() ?? 0,
      uploadLoadedPingMs:
          (json['uploadLoadedPingMs'] as num?)?.toDouble() ?? 0,
      bytesDownloaded: (json['bytesDownloaded'] as num?)?.toInt() ?? 0,
      bytesUploaded: (json['bytesUploaded'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.toDouble() ?? 0,
      downloadSamples: dlRaw.whereType<num>().map((e) => e.toDouble()).toList(),
      uploadSamples: ulRaw.whereType<num>().map((e) => e.toDouble()).toList(),
      burstThrottlingDetected: json['burstThrottlingDetected'] as bool? ?? false,
      telemetry: WifiTelemetry.fromJson(
        json['telemetry'] as Map<String, dynamic>? ?? const {},
      ),
      bufferbloat: BufferbloatReport.fromJson(
        json['bufferbloat'] as Map<String, dynamic>? ?? const {},
      ),
      experience: ExperienceScore.fromJson(
        json['experience'] as Map<String, dynamic>? ?? const {},
      ),
      diagnosis: NetworkDiagnosis.fromJson(
        json['diagnosis'] as Map<String, dynamic>? ?? const {},
      ),
      isScheduled: json['isScheduled'] as bool? ?? false,
      syncedToCloud: json['syncedToCloud'] as bool? ?? false,
    );
  }

  Map<String, Object?> toSqlRow() {
    return {
      'id': id,
      'timestamp_ms': timestamp.millisecondsSinceEpoch,
      'mode': mode.name,
      'isp_name': telemetry.ispName ?? telemetry.displayNetworkLabel,
      'connection_type': telemetry.connectionType,
      'download_mbps': downloadMbps,
      'upload_mbps': uploadMbps,
      'idle_ping_ms': idlePingMs,
      'is_scheduled': isScheduled ? 1 : 0,
      'synced_to_cloud': syncedToCloud ? 1 : 0,
      'payload_json': jsonEncode(toJson()),
    };
  }

  factory SpeedTestResult.fromSqlRow(Map<String, Object?> row) {
    final payload = row['payload_json'] as String? ?? '{}';
    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    final synced = (row['synced_to_cloud'] as int? ?? 0) == 1;
    return SpeedTestResult.fromJson(decoded).copyWith(syncedToCloud: synced);
  }
}
