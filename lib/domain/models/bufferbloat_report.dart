import 'test_mode.dart';

class BufferbloatReport {
  const BufferbloatReport({
    required this.idlePingMs,
    required this.downloadLoadedPingMs,
    required this.uploadLoadedPingMs,
    required this.downloadLatencyDeltaMs,
    required this.uploadLatencyDeltaMs,
    required this.maxDeltaMs,
    required this.grade,
  });

  final double idlePingMs;
  final double downloadLoadedPingMs;
  final double uploadLoadedPingMs;
  final double downloadLatencyDeltaMs;
  final double uploadLatencyDeltaMs;
  final double maxDeltaMs;
  final BufferbloatGrade grade;

  Map<String, dynamic> toJson() {
    return {
      'idlePingMs': idlePingMs,
      'downloadLoadedPingMs': downloadLoadedPingMs,
      'uploadLoadedPingMs': uploadLoadedPingMs,
      'downloadLatencyDeltaMs': downloadLatencyDeltaMs,
      'uploadLatencyDeltaMs': uploadLatencyDeltaMs,
      'maxDeltaMs': maxDeltaMs,
      'grade': grade.label,
    };
  }

  factory BufferbloatReport.fromJson(Map<String, dynamic> json) {
    return BufferbloatReport(
      idlePingMs: (json['idlePingMs'] as num?)?.toDouble() ?? 0,
      downloadLoadedPingMs:
          (json['downloadLoadedPingMs'] as num?)?.toDouble() ?? 0,
      uploadLoadedPingMs:
          (json['uploadLoadedPingMs'] as num?)?.toDouble() ?? 0,
      downloadLatencyDeltaMs:
          (json['downloadLatencyDeltaMs'] as num?)?.toDouble() ?? 0,
      uploadLatencyDeltaMs:
          (json['uploadLatencyDeltaMs'] as num?)?.toDouble() ?? 0,
      maxDeltaMs: (json['maxDeltaMs'] as num?)?.toDouble() ?? 0,
      grade: BufferbloatGrade.fromLabel(json['grade'] as String?),
    );
  }
}
