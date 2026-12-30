import 'dart:async';
import 'dart:io';

import '../../domain/models/diagnostic_models.dart';

class StabilityMonitorService {
  StabilityMonitorService();

  bool _stopped = false;

  void stop() {
    _stopped = true;
  }

  Stream<StabilitySessionReport> monitor({
    String host = '1.1.1.1',
    int port = 443,
    Duration duration = const Duration(seconds: 60),
    Duration interval = const Duration(milliseconds: 500),
  }) async* {
    _stopped = false;
    final samples = <StabilityProbePoint>[];
    final watch = Stopwatch()..start();
    var idx = 0;

    while (!_stopped && watch.elapsed < duration) {
      final probeMs = await _tcpPing(host, port);
      final timedOut = probeMs == null;

      final successful = samples
          .where((s) => !s.timedOut && s.latencyMs != null)
          .map((s) => s.latencyMs!)
          .toList()
        ..sort();
      final baseline = successful.isNotEmpty
          ? successful[successful.length ~/ 2]
          : (probeMs ?? 40.0);

      final isSpike =
          !timedOut && (probeMs > 150.0 || probeMs > baseline * 2.3);

      samples.add(
        StabilityProbePoint(
          index: idx++,
          timestamp: DateTime.now(),
          latencyMs: probeMs,
          timedOut: timedOut,
          isSpike: isSpike,
        ),
      );

      yield _buildReport(samples, watch.elapsedMilliseconds / 1000.0);

      if (_stopped || watch.elapsed >= duration) break;
      await Future<void>.delayed(interval);
    }

    watch.stop();
  }

  Future<double?> _tcpPing(String host, int port) async {
    Socket? socket;
    try {
      final sw = Stopwatch()..start();
      socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 1500),
      );
      sw.stop();
      return (sw.elapsedMicroseconds / 1000.0);
    } catch (_) {
      return null;
    } finally {
      socket?.destroy();
    }
  }

  StabilitySessionReport _buildReport(
    List<StabilityProbePoint> samples,
    double elapsedSeconds,
  ) {
    final sent = samples.length;
    final okPoints =
        samples.where((s) => !s.timedOut && s.latencyMs != null).toList();
    final received = okPoints.length;
    final lossPercent = sent > 0 ? ((sent - received) / sent) * 100.0 : 0.0;

    final latencies = okPoints.map((e) => e.latencyMs!).toList()..sort();
    final minMs = latencies.isNotEmpty ? latencies.first : 0.0;
    final p50 = _percentile(latencies, 0.50);
    final p95 = _percentile(latencies, 0.95);
    final p99 = _percentile(latencies, 0.99);

    var jitter = 0.0;
    if (okPoints.length > 1) {
      for (var i = 1; i < okPoints.length; i++) {
        jitter += (okPoints[i].latencyMs! - okPoints[i - 1].latencyMs!).abs();
      }
      jitter /= (okPoints.length - 1);
    }

    final microDrops =
        samples.where((s) => s.timedOut || s.isSpike).length;

    return StabilitySessionReport(
      samples: List<StabilityProbePoint>.unmodifiable(samples),
      sentCount: sent,
      receivedCount: received,
      packetLossPercent: (lossPercent * 10).round() / 10.0,
      minMs: (minMs * 10).round() / 10.0,
      p50Ms: (p50 * 10).round() / 10.0,
      p95Ms: (p95 * 10).round() / 10.0,
      p99Ms: (p99 * 10).round() / 10.0,
      jitterMs: (jitter * 10).round() / 10.0,
      microDropsCount: microDrops,
      durationSeconds: (elapsedSeconds * 10).round() / 10.0,
    );
  }

  double _percentile(List<double> sorted, double p) {
    if (sorted.isEmpty) return 0.0;
    final idx = ((sorted.length - 1) * p).round().clamp(0, sorted.length - 1);
    return sorted[idx];
  }
}
