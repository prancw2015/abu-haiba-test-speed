enum DiagnosisSeverity {
  healthy,
  info,
  warning,
  critical;

  static DiagnosisSeverity fromName(String? value) {
    return DiagnosisSeverity.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DiagnosisSeverity.info,
    );
  }
}

class DiagnosisIssue {
  const DiagnosisIssue({
    required this.code,
    required this.severity,
    required this.titleAr,
    required this.titleEn,
    required this.causeAr,
    required this.causeEn,
    required this.fixAr,
    required this.fixEn,
  });

  final String code;
  final DiagnosisSeverity severity;
  final String titleAr;
  final String titleEn;
  final String causeAr;
  final String causeEn;
  final String fixAr;
  final String fixEn;

  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String cause(bool isArabic) => isArabic ? causeAr : causeEn;
  String fix(bool isArabic) => isArabic ? fixAr : fixEn;

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'severity': severity.name,
      'titleAr': titleAr,
      'titleEn': titleEn,
      'causeAr': causeAr,
      'causeEn': causeEn,
      'fixAr': fixAr,
      'fixEn': fixEn,
    };
  }

  factory DiagnosisIssue.fromJson(Map<String, dynamic> json) {
    return DiagnosisIssue(
      code: json['code'] as String? ?? 'unknown',
      severity: DiagnosisSeverity.fromName(json['severity'] as String?),
      titleAr: json['titleAr'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      causeAr: json['causeAr'] as String? ?? '',
      causeEn: json['causeEn'] as String? ?? '',
      fixAr: json['fixAr'] as String? ?? '',
      fixEn: json['fixEn'] as String? ?? '',
    );
  }
}

class NetworkDiagnosis {
  const NetworkDiagnosis({
    required this.overallSeverity,
    required this.issues,
  });

  final DiagnosisSeverity overallSeverity;
  final List<DiagnosisIssue> issues;

  Map<String, dynamic> toJson() {
    return {
      'overallSeverity': overallSeverity.name,
      'issues': issues.map((e) => e.toJson()).toList(),
    };
  }

  factory NetworkDiagnosis.fromJson(Map<String, dynamic> json) {
    final rawIssues = json['issues'] as List<dynamic>? ?? const [];
    return NetworkDiagnosis(
      overallSeverity:
          DiagnosisSeverity.fromName(json['overallSeverity'] as String?),
      issues: rawIssues
          .whereType<Map<String, dynamic>>()
          .map(DiagnosisIssue.fromJson)
          .toList(),
    );
  }
}
