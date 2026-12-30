import 'dart:math' as math;

import '../models/bufferbloat_report.dart';
import '../models/test_mode.dart';

class BufferbloatAnalyzer {
  const BufferbloatAnalyzer();

  BufferbloatReport analyze({
    required double idlePingMs,
    required double downloadLoadedPingMs,
    required double uploadLoadedPingMs,
  }) {
    final safeIdle = math.max(0.0, idlePingMs);
    final safeDlLoaded = math.max(safeIdle, downloadLoadedPingMs);
    final safeUlLoaded = math.max(safeIdle, uploadLoadedPingMs);

    final dlDelta = math.max(0.0, safeDlLoaded - safeIdle);
    final ulDelta = math.max(0.0, safeUlLoaded - safeIdle);
    final maxDelta = math.max(dlDelta, ulDelta);

    final grade = _gradeForDelta(maxDelta);

    return BufferbloatReport(
      idlePingMs: safeIdle,
      downloadLoadedPingMs: safeDlLoaded,
      uploadLoadedPingMs: safeUlLoaded,
      downloadLatencyDeltaMs: dlDelta,
      uploadLatencyDeltaMs: ulDelta,
      maxDeltaMs: maxDelta,
      grade: grade,
    );
  }

  BufferbloatGrade _gradeForDelta(double deltaMs) {
    if (deltaMs < 5) return BufferbloatGrade.aPlus;
    if (deltaMs < 30) return BufferbloatGrade.a;
    if (deltaMs < 60) return BufferbloatGrade.b;
    if (deltaMs < 200) return BufferbloatGrade.c;
    if (deltaMs < 400) return BufferbloatGrade.d;
    return BufferbloatGrade.f;
  }
}
