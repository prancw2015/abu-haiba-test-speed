import '../models/diagnostic_models.dart';
import '../models/speed_test_result.dart';
import '../models/test_mode.dart';

class AnalyticsAggregator {
  const AnalyticsAggregator();

  List<TimeBucketAggregateStats> groupByTimeBucket(
    List<SpeedTestResult> results,
  ) {
    final buckets = <TimeBucket, List<SpeedTestResult>>{
      for (final b in TimeBucket.values) b: <SpeedTestResult>[],
    };

    for (final r in results) {
      buckets[r.timeBucket]!.add(r);
    }

    return TimeBucket.values.map((bucket) {
      final list = buckets[bucket]!;
      if (list.isEmpty) {
        return TimeBucketAggregateStats(
          bucket: bucket,
          testCount: 0,
          avgDownloadMbps: 0,
          avgUploadMbps: 0,
          avgPingMs: 0,
          avgJitterMs: 0,
        );
      }
      final count = list.length;
      return TimeBucketAggregateStats(
        bucket: bucket,
        testCount: count,
        avgDownloadMbps:
            list.fold<double>(0, (s, e) => s + e.downloadMbps) / count,
        avgUploadMbps: list.fold<double>(0, (s, e) => s + e.uploadMbps) / count,
        avgPingMs: list.fold<double>(0, (s, e) => s + e.idlePingMs) / count,
        avgJitterMs: list.fold<double>(0, (s, e) => s + e.jitterMs) / count,
      );
    }).toList();
  }

  List<IspAggregateStats> groupByIsp(List<SpeedTestResult> results) {
    final grouped = <String, List<SpeedTestResult>>{};
    for (final r in results) {
      final rawIsp = (r.telemetry.ispName ?? '').trim();
      final label = rawIsp.isNotEmpty
          ? rawIsp
          : r.telemetry.displayNetworkLabel;
      grouped.putIfAbsent(label, () => <SpeedTestResult>[]).add(r);
    }

    final stats = grouped.entries.map((entry) {
      final list = entry.value;
      final count = list.length;
      return IspAggregateStats(
        ispName: entry.key,
        testCount: count,
        avgDownloadMbps:
            list.fold<double>(0, (s, e) => s + e.downloadMbps) / count,
        avgUploadMbps: list.fold<double>(0, (s, e) => s + e.uploadMbps) / count,
        avgPingMs: list.fold<double>(0, (s, e) => s + e.idlePingMs) / count,
        avgBufferbloatDeltaMs:
            list.fold<double>(0, (s, e) => s + e.bufferbloat.maxDeltaMs) /
                count,
        isCommunityData: false,
      );
    }).toList();

    stats.sort((a, b) => b.avgDownloadMbps.compareTo(a.avgDownloadMbps));
    return stats;
  }

  /// Calculates percentage difference between peak evening (18:00-24:00)
  /// and off-peak morning (06:00-12:00) download speed.
  /// Returns negative when peak is slower than morning (e.g. -28.0 means 28% slower).
  double? peakVsMorningDeltaPercent(List<SpeedTestResult> results) {
    final buckets = groupByTimeBucket(results);
    final morning =
        buckets.firstWhere((b) => b.bucket == TimeBucket.morning);
    final peak =
        buckets.firstWhere((b) => b.bucket == TimeBucket.peakEvening);

    if (morning.testCount == 0 ||
        peak.testCount == 0 ||
        morning.avgDownloadMbps <= 0) {
      return null;
    }

    return ((peak.avgDownloadMbps - morning.avgDownloadMbps) /
            morning.avgDownloadMbps) *
        100.0;
  }
}
