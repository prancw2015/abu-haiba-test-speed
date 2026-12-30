import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/models/diagnostic_models.dart';
import '../../domain/models/speed_test_result.dart';
import '../../domain/models/test_mode.dart';
import '../../domain/models/wifi_telemetry.dart';
import '../../domain/use_cases/bufferbloat_analyzer.dart';
import '../../domain/use_cases/experience_scorer.dart';
import '../../domain/use_cases/smart_network_doctor.dart';

class SpeedTestProgress {
  const SpeedTestProgress({
    required this.phase,
    required this.currentMbps,
    required this.progressFraction,
    required this.bytesUsed,
    this.idlePingMs,
    this.jitterMs,
    this.packetLossPercent,
    this.liveLoadedPingMs,
    this.downloadMbps,
    this.uploadMbps,
    this.liveSamples = const [],
  });

  final SpeedTestPhase phase;
  final double currentMbps;
  final double progressFraction;
  final int bytesUsed;
  final double? idlePingMs;
  final double? jitterMs;
  final double? packetLossPercent;
  final double? liveLoadedPingMs;
  final double? downloadMbps;
  final double? uploadMbps;
  final List<double> liveSamples;
}

class SpeedTestEngine {
  SpeedTestEngine({
    HttpClient Function()? httpClientFactory,
    this._bufferbloatAnalyzer = const BufferbloatAnalyzer(),
    this._experienceScorer = const ExperienceScorer(),
    this._networkDoctor = const SmartNetworkDoctor(),
  })  : _httpClientFactory = httpClientFactory ?? _defaultHttpClient;

  final HttpClient Function() _httpClientFactory;
  final BufferbloatAnalyzer _bufferbloatAnalyzer;
  final ExperienceScorer _experienceScorer;
  final SmartNetworkDoctor _networkDoctor;

  bool _cancelled = false;
  final List<HttpClient> _activeClients = [];

  static HttpClient _defaultHttpClient() {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..idleTimeout = const Duration(seconds: 5)
      ..autoUncompress = false;
    return client;
  }

  static const String defaultCloudRunUrl =
      'https://abu-haiba-speed-backend-jar5aeenfa-ey.a.run.app';

  static List<SpeedServerNode> defaultServers(String customBaseUrl) {
    final servers = <SpeedServerNode>[
      const SpeedServerNode(
        id: 'cloudflare_edge',
        nameAr: 'Cloudflare العالمي (الأقرب تلقائياً)',
        nameEn: 'Cloudflare Global Edge (Auto Nearest)',
        host: 'speed.cloudflare.com',
        downloadBaseUrl: 'https://speed.cloudflare.com/__down?bytes=',
        uploadUrl: 'https://speed.cloudflare.com/__up',
        pingUrl: 'https://speed.cloudflare.com/__down?bytes=0',
      ),
      const SpeedServerNode(
        id: 'abuhaiba_cloud_run',
        nameAr: 'خادم أبوهيبه السحابي (Cloud Run - أوروبا)',
        nameEn: 'Abu Haiba Cloud Server (Cloud Run - Europe)',
        host: 'abu-haiba-speed-backend-jar5aeenfa-ey.a.run.app',
        downloadBaseUrl: '$defaultCloudRunUrl/api/download?bytes=',
        uploadUrl: '$defaultCloudRunUrl/api/upload',
        pingUrl: '$defaultCloudRunUrl/api/ping',
      ),
    ];

    final cleaned = customBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isNotEmpty) {
      final uri = Uri.tryParse(cleaned);
      servers.add(
        SpeedServerNode(
          id: 'custom_server',
          nameAr: 'خادمك المخصص (${uri?.host ?? cleaned})',
          nameEn: 'Custom Server (${uri?.host ?? cleaned})',
          host: uri?.host ?? cleaned,
          downloadBaseUrl: '$cleaned/api/download?bytes=',
          uploadUrl: '$cleaned/api/upload',
          pingUrl: '$cleaned/api/ping',
          isCustom: true,
        ),
      );
    }

    return servers;
  }

  void cancel() {
    _cancelled = true;
    for (final client in List<HttpClient>.from(_activeClients)) {
      try {
        client.close(force: true);
      } catch (_) {}
    }
    _activeClients.clear();
  }

  HttpClient _createTrackedClient() {
    final client = _httpClientFactory();
    _activeClients.add(client);
    return client;
  }

  Future<SpeedTestResult> runTest({
    required SpeedTestMode mode,
    required SpeedServerNode server,
    required WifiTelemetry telemetry,
    int ecoCapMb = 15,
    bool isScheduled = false,
    void Function(SpeedTestProgress progress)? onProgress,
  }) async {
    _cancelled = false;
    final totalWatch = Stopwatch()..start();
    final ecoCapBytes =
        mode == SpeedTestMode.eco ? math.max(4, ecoCapMb) * 1024 * 1024 : null;
    final dlBudgetBytes =
        ecoCapBytes != null ? (ecoCapBytes * 0.65).round() : null;
    final ulBudgetBytes =
        ecoCapBytes != null ? (ecoCapBytes * 0.35).round() : null;

    var bytesUsedTotal = 0;

    try {
      onProgress?.call(
        const SpeedTestProgress(
          phase: SpeedTestPhase.pingIdle,
          currentMbps: 0,
          progressFraction: 0.05,
          bytesUsed: 0,
        ),
      );

      // 1. Idle Ping + Jitter + Packet Loss
      final pingStats = await _measureIdlePing(
        pingUrl: server.pingUrl,
        probeCount: mode == SpeedTestMode.eco ? 8 : 12,
      );
      if (_cancelled) throw StateError('Speed test cancelled');

      onProgress?.call(
        SpeedTestProgress(
          phase: SpeedTestPhase.download,
          currentMbps: 0,
          progressFraction: 0.18,
          bytesUsed: bytesUsedTotal,
          idlePingMs: pingStats.medianMs,
          jitterMs: pingStats.jitterMs,
          packetLossPercent: pingStats.packetLossPercent,
        ),
      );

      // 2. Download phase + loaded ping
      final dlResult = await _measureDownload(
        server: server,
        mode: mode,
        byteBudget: dlBudgetBytes,
        onTick: (mbps, bytes, fraction, loadedPing, samples) {
          onProgress?.call(
            SpeedTestProgress(
              phase: SpeedTestPhase.download,
              currentMbps: mbps,
              progressFraction: 0.18 + fraction * 0.42,
              bytesUsed: bytesUsedTotal + bytes,
              idlePingMs: pingStats.medianMs,
              jitterMs: pingStats.jitterMs,
              packetLossPercent: pingStats.packetLossPercent,
              liveLoadedPingMs: loadedPing,
              downloadMbps: mbps,
              liveSamples: samples,
            ),
          );
        },
      );
      bytesUsedTotal += dlResult.bytesTransferred;
      if (_cancelled) throw StateError('Speed test cancelled');

      // 3. Upload phase + loaded ping
      final ulResult = await _measureUpload(
        server: server,
        mode: mode,
        byteBudget: ulBudgetBytes,
        onTick: (mbps, bytes, fraction, loadedPing, samples) {
          onProgress?.call(
            SpeedTestProgress(
              phase: SpeedTestPhase.upload,
              currentMbps: mbps,
              progressFraction: 0.60 + fraction * 0.34,
              bytesUsed: bytesUsedTotal + bytes,
              idlePingMs: pingStats.medianMs,
              jitterMs: pingStats.jitterMs,
              packetLossPercent: pingStats.packetLossPercent,
              liveLoadedPingMs: loadedPing,
              downloadMbps: dlResult.sustainedMbps,
              uploadMbps: mbps,
              liveSamples: samples,
            ),
          );
        },
      );
      bytesUsedTotal += ulResult.bytesTransferred;
      if (_cancelled) throw StateError('Speed test cancelled');

      onProgress?.call(
        SpeedTestProgress(
          phase: SpeedTestPhase.bufferbloatAnalysis,
          currentMbps: ulResult.sustainedMbps,
          progressFraction: 0.96,
          bytesUsed: bytesUsedTotal,
          idlePingMs: pingStats.medianMs,
          jitterMs: pingStats.jitterMs,
          packetLossPercent: pingStats.packetLossPercent,
          downloadMbps: dlResult.sustainedMbps,
          uploadMbps: ulResult.sustainedMbps,
        ),
      );

      final dlLoadedPing = dlResult.loadedPingMedianMs ?? pingStats.medianMs;
      final ulLoadedPing = ulResult.loadedPingMedianMs ?? pingStats.medianMs;

      final bufferbloat = _bufferbloatAnalyzer.analyze(
        idlePingMs: pingStats.medianMs,
        downloadLoadedPingMs: dlLoadedPing,
        uploadLoadedPingMs: ulLoadedPing,
      );

      final experience = _experienceScorer.score(
        downloadMbps: dlResult.sustainedMbps,
        uploadMbps: ulResult.sustainedMbps,
        idlePingMs: pingStats.medianMs,
        jitterMs: pingStats.jitterMs,
        packetLossPercent: pingStats.packetLossPercent,
        bufferbloat: bufferbloat,
      );

      final burstDetected = _detectBurstThrottling(dlResult.samples);

      final diagnosis = _networkDoctor.diagnose(
        downloadMbps: dlResult.sustainedMbps,
        uploadMbps: ulResult.sustainedMbps,
        idlePingMs: pingStats.medianMs,
        jitterMs: pingStats.jitterMs,
        packetLossPercent: pingStats.packetLossPercent,
        burstThrottlingDetected: burstDetected,
        bufferbloat: bufferbloat,
        telemetry: telemetry,
      );

      totalWatch.stop();

      return SpeedTestResult(
        id: 'np_${DateTime.now().microsecondsSinceEpoch}',
        timestamp: DateTime.now(),
        mode: mode,
        serverName: server.nameEn,
        serverHost: server.host,
        downloadMbps: _round2(dlResult.sustainedMbps),
        uploadMbps: _round2(ulResult.sustainedMbps),
        idlePingMs: _round2(pingStats.medianMs),
        minPingMs: _round2(pingStats.minMs),
        jitterMs: _round2(pingStats.jitterMs),
        packetLossPercent: _round2(pingStats.packetLossPercent),
        downloadLoadedPingMs: _round2(dlLoadedPing),
        uploadLoadedPingMs: _round2(ulLoadedPing),
        bytesDownloaded: dlResult.bytesTransferred,
        bytesUploaded: ulResult.bytesTransferred,
        durationSeconds: _round2(totalWatch.elapsedMilliseconds / 1000.0),
        downloadSamples: dlResult.samples.map(_round2).toList(),
        uploadSamples: ulResult.samples.map(_round2).toList(),
        burstThrottlingDetected: burstDetected,
        telemetry: telemetry,
        bufferbloat: bufferbloat,
        experience: experience,
        diagnosis: diagnosis,
        isScheduled: isScheduled,
      );
    } finally {
      for (final client in List<HttpClient>.from(_activeClients)) {
        try {
          client.close(force: true);
        } catch (_) {}
      }
      _activeClients.clear();
    }
  }

  Future<_PingStats> _measureIdlePing({
    required String pingUrl,
    required int probeCount,
  }) async {
    final client = _createTrackedClient();
    final uri = Uri.parse(pingUrl);

    // Warm-up connection (DNS + TLS) — discarded from latency math
    try {
      await _singleHttpPing(client, uri);
    } catch (_) {}

    final rtts = <double>[];
    var failures = 0;

    for (var i = 0; i < probeCount; i++) {
      if (_cancelled) break;
      try {
        final ms = await _singleHttpPing(client, uri);
        rtts.add(ms);
      } catch (_) {
        failures++;
      }
      if (i < probeCount - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 70));
      }
    }

    if (rtts.isEmpty) {
      throw const SocketException('Unable to reach speed test server');
    }

    final sorted = List<double>.from(rtts)..sort();
    final median = _median(sorted);
    final minMs = sorted.first;

    var jitterSum = 0.0;
    for (var i = 1; i < rtts.length; i++) {
      jitterSum += (rtts[i] - rtts[i - 1]).abs();
    }
    final jitter = rtts.length > 1 ? jitterSum / (rtts.length - 1) : 0.0;
    final totalSent = rtts.length + failures;
    final lossPercent = totalSent > 0 ? (failures / totalSent) * 100.0 : 0.0;

    return _PingStats(
      medianMs: median,
      minMs: minMs,
      jitterMs: jitter,
      packetLossPercent: lossPercent,
    );
  }

  Future<double> _singleHttpPing(HttpClient client, Uri uri) async {
    final sw = Stopwatch()..start();
    final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
    req.headers.set(HttpHeaders.cacheControlHeader, 'no-store, no-cache');
    req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    final resp = await req.close().timeout(const Duration(seconds: 4));
    await resp.drain<void>();
    sw.stop();
    if (resp.statusCode >= 500) {
      throw HttpException('Server error ${resp.statusCode}', uri: uri);
    }
    return sw.elapsedMicroseconds / 1000.0;
  }

  Future<_TransferPhaseResult> _measureDownload({
    required SpeedServerNode server,
    required SpeedTestMode mode,
    required int? byteBudget,
    required void Function(
      double currentMbps,
      int bytesTransferred,
      double fraction,
      double? loadedPingMs,
      List<double> samples,
    ) onTick,
  }) async {
    final maxDuration = mode == SpeedTestMode.eco
        ? const Duration(milliseconds: 4500)
        : mode == SpeedTestMode.gaming
            ? const Duration(seconds: 8)
            : const Duration(seconds: 10);
    final streamCount = mode == SpeedTestMode.eco ? 2 : 4;
    final chunkSizes = mode == SpeedTestMode.eco
        ? [512 * 1024, 1024 * 1024, 2 * 1024 * 1024]
        : [1024 * 1024, 4 * 1024 * 1024, 10 * 1024 * 1024, 25 * 1024 * 1024];

    final client = _createTrackedClient();
    final pingClient = _createTrackedClient();
    final pingUri = Uri.parse(server.pingUrl);

    var totalBytes = 0;
    var lastSampleBytes = 0;
    var lastSampleMs = 0;
    var done = false;
    final samples = <double>[];
    final loadedPings = <double>[];
    final phaseWatch = Stopwatch()..start();

    Timer? samplerTimer;
    Timer? loadedPingTimer;

    samplerTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final elapsedMs = phaseWatch.elapsedMilliseconds;
      final deltaMs = elapsedMs - lastSampleMs;
      final deltaBytes = totalBytes - lastSampleBytes;
      if (deltaMs > 0) {
        final instantMbps = (deltaBytes * 8.0) / (deltaMs * 1000.0);
        samples.add(instantMbps);
        lastSampleBytes = totalBytes;
        lastSampleMs = elapsedMs;

        final timeFraction = elapsedMs / maxDuration.inMilliseconds;
        final budgetFraction =
            byteBudget != null && byteBudget > 0 ? totalBytes / byteBudget : 0.0;
        final fraction = math.max(timeFraction, budgetFraction).clamp(0.0, 1.0);

        onTick(
          instantMbps,
          totalBytes,
          fraction,
          loadedPings.isNotEmpty ? loadedPings.last : null,
          List<double>.unmodifiable(samples),
        );
      }

      if (elapsedMs >= maxDuration.inMilliseconds ||
          (byteBudget != null && totalBytes >= byteBudget)) {
        done = true;
      }
    });

    loadedPingTimer = Timer.periodic(const Duration(milliseconds: 450), (_) async {
      if (done || _cancelled) return;
      try {
        final ms = await _singleHttpPing(pingClient, pingUri);
        loadedPings.add(ms);
      } catch (_) {}
    });

    Future<void> worker(int workerId) async {
      var chunkIdx = 0;
      while (!done && !_cancelled) {
        if (byteBudget != null && totalBytes >= byteBudget) {
          done = true;
          break;
        }
        var requestBytes = chunkSizes[math.min(chunkIdx, chunkSizes.length - 1)];
        if (byteBudget != null) {
          final remaining = byteBudget - totalBytes;
          if (remaining <= 0) {
            done = true;
            break;
          }
          requestBytes = math.min(requestBytes, math.max(128 * 1024, remaining));
        }

        final url =
            '${server.downloadBaseUrl}$requestBytes&r=${DateTime.now().microsecondsSinceEpoch}_$workerId';
        final uri = Uri.parse(url);
        try {
          final req =
              await client.getUrl(uri).timeout(const Duration(seconds: 6));
          req.headers.set(HttpHeaders.cacheControlHeader, 'no-store, no-cache');
          req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
          final resp = await req.close().timeout(const Duration(seconds: 8));
          await for (final chunk in resp) {
            if (_cancelled || done) break;
            totalBytes += chunk.length;
            if (byteBudget != null && totalBytes >= byteBudget) {
              done = true;
              break;
            }
          }
          chunkIdx++;
        } catch (_) {
          if (done || _cancelled) break;
          await Future<void>.delayed(const Duration(milliseconds: 120));
        }
      }
    }

    await Future.wait(List.generate(streamCount, worker));
    samplerTimer.cancel();
    loadedPingTimer.cancel();
    phaseWatch.stop();

    final sustained = _computeSustainedMbps(
      samples: samples,
      totalBytes: totalBytes,
      elapsedMs: phaseWatch.elapsedMilliseconds,
    );

    return _TransferPhaseResult(
      sustainedMbps: sustained,
      bytesTransferred: totalBytes,
      samples: samples,
      loadedPingMedianMs:
          loadedPings.isNotEmpty ? _median(List.from(loadedPings)..sort()) : null,
    );
  }

  Future<_TransferPhaseResult> _measureUpload({
    required SpeedServerNode server,
    required SpeedTestMode mode,
    required int? byteBudget,
    required void Function(
      double currentMbps,
      int bytesTransferred,
      double fraction,
      double? loadedPingMs,
      List<double> samples,
    ) onTick,
  }) async {
    final maxDuration = mode == SpeedTestMode.eco
        ? const Duration(milliseconds: 4000)
        : mode == SpeedTestMode.gaming
            ? const Duration(seconds: 7)
            : const Duration(seconds: 8);
    final streamCount = mode == SpeedTestMode.eco ? 2 : 3;

    // Pre-allocate uncompressible pseudo-random payload buffers once
    final rng = math.Random(42);
    final smallPayload =
        Uint8List.fromList(List.generate(256 * 1024, (_) => rng.nextInt(256)));
    final mediumPayload =
        Uint8List.fromList(List.generate(1024 * 1024, (_) => rng.nextInt(256)));

    final client = _createTrackedClient();
    final pingClient = _createTrackedClient();
    final uploadUri = Uri.parse(server.uploadUrl);
    final pingUri = Uri.parse(server.pingUrl);

    var totalBytes = 0;
    var lastSampleBytes = 0;
    var lastSampleMs = 0;
    var done = false;
    final samples = <double>[];
    final loadedPings = <double>[];
    final phaseWatch = Stopwatch()..start();

    final samplerTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final elapsedMs = phaseWatch.elapsedMilliseconds;
      final deltaMs = elapsedMs - lastSampleMs;
      final deltaBytes = totalBytes - lastSampleBytes;
      if (deltaMs > 0) {
        final instantMbps = (deltaBytes * 8.0) / (deltaMs * 1000.0);
        samples.add(instantMbps);
        lastSampleBytes = totalBytes;
        lastSampleMs = elapsedMs;

        final timeFraction = elapsedMs / maxDuration.inMilliseconds;
        final budgetFraction =
            byteBudget != null && byteBudget > 0 ? totalBytes / byteBudget : 0.0;
        final fraction = math.max(timeFraction, budgetFraction).clamp(0.0, 1.0);

        onTick(
          instantMbps,
          totalBytes,
          fraction,
          loadedPings.isNotEmpty ? loadedPings.last : null,
          List<double>.unmodifiable(samples),
        );
      }

      if (elapsedMs >= maxDuration.inMilliseconds ||
          (byteBudget != null && totalBytes >= byteBudget)) {
        done = true;
      }
    });

    final loadedPingTimer =
        Timer.periodic(const Duration(milliseconds: 450), (_) async {
      if (done || _cancelled) return;
      try {
        final ms = await _singleHttpPing(pingClient, pingUri);
        loadedPings.add(ms);
      } catch (_) {}
    });

    Future<void> worker(int workerId) async {
      var iteration = 0;
      while (!done && !_cancelled) {
        if (byteBudget != null && totalBytes >= byteBudget) {
          done = true;
          break;
        }
        var payload =
            (iteration == 0 || mode == SpeedTestMode.eco)
                ? smallPayload
                : mediumPayload;
        if (byteBudget != null) {
          final remaining = byteBudget - totalBytes;
          if (remaining <= 0) {
            done = true;
            break;
          }
          if (remaining < payload.length) {
            payload = Uint8List.sublistView(
              payload,
              0,
              math.max(32 * 1024, remaining),
            );
          }
        }

        try {
          final req =
              await client.postUrl(uploadUri).timeout(const Duration(seconds: 6));
          req.headers.set(
            HttpHeaders.contentTypeHeader,
            'application/octet-stream',
          );
          req.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
          req.contentLength = payload.length;

          // Stream in 64KB slices so progress updates reflect wire pacing
          const sliceSize = 64 * 1024;
          for (var offset = 0; offset < payload.length; offset += sliceSize) {
            if (_cancelled || done) break;
            final end = math.min(offset + sliceSize, payload.length);
            req.add(Uint8List.sublistView(payload, offset, end));
            await req.flush();
            totalBytes += (end - offset);
          }

          final resp = await req.close().timeout(const Duration(seconds: 8));
          await resp.drain<void>();
          iteration++;
        } catch (_) {
          if (done || _cancelled) break;
          await Future<void>.delayed(const Duration(milliseconds: 120));
        }
      }
    }

    await Future.wait(List.generate(streamCount, worker));
    samplerTimer.cancel();
    loadedPingTimer.cancel();
    phaseWatch.stop();

    final sustained = _computeSustainedMbps(
      samples: samples,
      totalBytes: totalBytes,
      elapsedMs: phaseWatch.elapsedMilliseconds,
    );

    return _TransferPhaseResult(
      sustainedMbps: sustained,
      bytesTransferred: totalBytes,
      samples: samples,
      loadedPingMedianMs:
          loadedPings.isNotEmpty ? _median(List.from(loadedPings)..sort()) : null,
    );
  }

  double _computeSustainedMbps({
    required List<double> samples,
    required int totalBytes,
    required int elapsedMs,
  }) {
    if (samples.length >= 6) {
      // Discard first ~25% TCP slow-start warm-up samples
      final warmup = (samples.length * 0.25).floor();
      final steady = samples.sublist(warmup).where((v) => v > 0).toList();
      if (steady.isNotEmpty) {
        steady.sort();
        // Use 70th percentile of steady window (closer to sustained peak capacity)
        final idx = ((steady.length - 1) * 0.7).round();
        return steady[idx];
      }
    }
    if (elapsedMs <= 0 || totalBytes <= 0) return 0;
    return (totalBytes * 8.0) / (elapsedMs * 1000.0);
  }

  bool _detectBurstThrottling(List<double> samples) {
    if (samples.length < 10) return false;
    final early = samples.sublist(2, math.min(7, samples.length));
    final late = samples.sublist((samples.length * 0.65).floor());
    if (early.isEmpty || late.isEmpty) return false;
    final earlyAvg = early.reduce((a, b) => a + b) / early.length;
    final lateAvg = late.reduce((a, b) => a + b) / late.length;
    return earlyAvg > 5.0 && lateAvg < earlyAvg * 0.58;
  }

  double _median(List<double> sorted) {
    if (sorted.isEmpty) return 0;
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }

  double _round2(double value) => (value * 100).round() / 100.0;
}

class _PingStats {
  const _PingStats({
    required this.medianMs,
    required this.minMs,
    required this.jitterMs,
    required this.packetLossPercent,
  });

  final double medianMs;
  final double minMs;
  final double jitterMs;
  final double packetLossPercent;
}

class _TransferPhaseResult {
  const _TransferPhaseResult({
    required this.sustainedMbps,
    required this.bytesTransferred,
    required this.samples,
    this.loadedPingMedianMs,
  });

  final double sustainedMbps;
  final int bytesTransferred;
  final List<double> samples;
  final double? loadedPingMedianMs;
}
