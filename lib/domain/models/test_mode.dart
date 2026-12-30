enum SpeedTestMode {
  standard,
  eco,
  gaming;

  static SpeedTestMode fromName(String? value) {
    return SpeedTestMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SpeedTestMode.standard,
    );
  }
}

enum SpeedTestPhase {
  idle,
  probingNetwork,
  pingIdle,
  download,
  upload,
  bufferbloatAnalysis,
  completed,
  failed,
}

enum TimeBucket {
  morning,
  afternoon,
  peakEvening,
  lateNight;

  static TimeBucket fromDateTime(DateTime dateTime) {
    final hour = dateTime.hour;
    if (hour >= 6 && hour < 12) return TimeBucket.morning;
    if (hour >= 12 && hour < 18) return TimeBucket.afternoon;
    if (hour >= 18 && hour < 24) return TimeBucket.peakEvening;
    return TimeBucket.lateNight;
  }

  static TimeBucket fromName(String? value) {
    return TimeBucket.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TimeBucket.morning,
    );
  }
}

enum BufferbloatGrade {
  aPlus('A+'),
  a('A'),
  b('B'),
  c('C'),
  d('D'),
  f('F');

  const BufferbloatGrade(this.label);
  final String label;

  static BufferbloatGrade fromLabel(String? label) {
    return BufferbloatGrade.values.firstWhere(
      (e) => e.label == label || e.name == label,
      orElse: () => BufferbloatGrade.b,
    );
  }
}
