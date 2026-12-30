import 'package:flutter_test/flutter_test.dart';
import 'package:netpulse/data/services/app_updater_service.dart';
import 'package:netpulse/domain/models/network_diagnosis.dart';
import 'package:netpulse/domain/models/speed_test_result.dart';
import 'package:netpulse/domain/models/test_mode.dart';
import 'package:netpulse/domain/models/wifi_telemetry.dart';
import 'package:netpulse/domain/use_cases/analytics_aggregator.dart';
import 'package:netpulse/domain/use_cases/bufferbloat_analyzer.dart';
import 'package:netpulse/domain/use_cases/experience_scorer.dart';
import 'package:netpulse/domain/use_cases/smart_network_doctor.dart';

void main() {
  group('BufferbloatAnalyzer', () {
    const analyzer = BufferbloatAnalyzer();

    test('grades A+ when latency delta is under 5ms', () {
      final report = analyzer.analyze(
        idlePingMs: 18,
        downloadLoadedPingMs: 21,
        uploadLoadedPingMs: 22,
      );
      expect(report.grade, equals(BufferbloatGrade.aPlus));
      expect(report.maxDeltaMs, equals(4));
    });

    test('grades F when loaded latency spikes >= 400ms', () {
      final report = analyzer.analyze(
        idlePingMs: 25,
        downloadLoadedPingMs: 180,
        uploadLoadedPingMs: 520,
      );
      expect(report.grade, equals(BufferbloatGrade.f));
      expect(report.maxDeltaMs, equals(495));
    });
  });

  group('ExperienceScorer', () {
    const scorer = ExperienceScorer();
    const analyzer = BufferbloatAnalyzer();

    test('scores high-speed low-latency fiber as excellent across categories', () {
      final bb = analyzer.analyze(
        idlePingMs: 14,
        downloadLoadedPingMs: 18,
        uploadLoadedPingMs: 20,
      );
      final score = scorer.score(
        downloadMbps: 120,
        uploadMbps: 40,
        idlePingMs: 14,
        jitterMs: 2.0,
        packetLossPercent: 0,
        bufferbloat: bb,
      );

      expect(score.gamingScore, greaterThanOrEqualTo(90));
      expect(score.videoCallScore, greaterThanOrEqualTo(90));
      expect(score.streamingScore, greaterThanOrEqualTo(90));
      expect(score.max4kStreams, equals(4));
      expect(score.max1080pStreams, equals(24));
    });

    test('penalizes gaming and video calls when loss and bufferbloat are severe', () {
      final bb = analyzer.analyze(
        idlePingMs: 40,
        downloadLoadedPingMs: 320,
        uploadLoadedPingMs: 480,
      );
      final score = scorer.score(
        downloadMbps: 18,
        uploadMbps: 1.0,
        idlePingMs: 110,
        jitterMs: 35,
        packetLossPercent: 3.5,
        bufferbloat: bb,
      );

      expect(score.gamingScore, lessThan(40));
      expect(score.videoCallScore, lessThan(45));
    });
  });

  group('SmartNetworkDoctor', () {
    const doctor = SmartNetworkDoctor();
    const analyzer = BufferbloatAnalyzer();

    test('detects weak Wi-Fi dBm, 2.4 GHz congestion, and bufferbloat', () {
      final bb = analyzer.analyze(
        idlePingMs: 20,
        downloadLoadedPingMs: 120,
        uploadLoadedPingMs: 350,
      );
      final diagnosis = doctor.diagnose(
        downloadMbps: 16,
        uploadMbps: 4,
        idlePingMs: 20,
        jitterMs: 24,
        packetLossPercent: 1.5,
        burstThrottlingDetected: true,
        bufferbloat: bb,
        telemetry: const WifiTelemetry(
          connectionType: 'wifi',
          rssiDbm: -82,
          band: '2.4 GHz',
        ),
      );

      final codes = diagnosis.issues.map((e) => e.code).toSet();
      expect(codes, contains('weak_wifi_signal'));
      expect(codes, contains('band_24ghz_congestion'));
      expect(codes, contains('bufferbloat_detected'));
      expect(codes, contains('packet_loss'));
      expect(codes, contains('high_jitter'));
      expect(codes, contains('burst_throttling'));
      expect(diagnosis.overallSeverity, equals(DiagnosisSeverity.critical));
    });

    test('reports healthy connection when all signals are optimal', () {
      final bb = analyzer.analyze(
        idlePingMs: 16,
        downloadLoadedPingMs: 22,
        uploadLoadedPingMs: 24,
      );
      final diagnosis = doctor.diagnose(
        downloadMbps: 95,
        uploadMbps: 25,
        idlePingMs: 16,
        jitterMs: 3,
        packetLossPercent: 0,
        burstThrottlingDetected: false,
        bufferbloat: bb,
        telemetry: const WifiTelemetry(
          connectionType: 'wifi',
          rssiDbm: -48,
          band: '5 GHz',
        ),
      );

      expect(diagnosis.overallSeverity, equals(DiagnosisSeverity.healthy));
      expect(diagnosis.issues.single.code, equals('healthy_connection'));
    });
  });

  group('AnalyticsAggregator & Serialization', () {
    const aggregator = AnalyticsAggregator();
    const analyzer = BufferbloatAnalyzer();
    const scorer = ExperienceScorer();
    const doctor = SmartNetworkDoctor();

    SpeedTestResult makeResult({
      required String id,
      required DateTime time,
      required double dl,
      required String isp,
    }) {
      final bb = analyzer.analyze(
        idlePingMs: 20,
        downloadLoadedPingMs: 35,
        uploadLoadedPingMs: 40,
      );
      const telemetry = WifiTelemetry(connectionType: 'wifi', ispName: 'WE');
      final finalTelemetry = telemetry.copyWith(ispName: isp);
      return SpeedTestResult(
        id: id,
        timestamp: time,
        mode: SpeedTestMode.standard,
        serverName: 'Edge',
        serverHost: 'speed.cloudflare.com',
        downloadMbps: dl,
        uploadMbps: dl / 4,
        idlePingMs: 20,
        minPingMs: 18,
        jitterMs: 3,
        packetLossPercent: 0,
        downloadLoadedPingMs: 35,
        uploadLoadedPingMs: 40,
        bytesDownloaded: 10000000,
        bytesUploaded: 2000000,
        durationSeconds: 12,
        downloadSamples: const [40, 42, 41],
        uploadSamples: const [10, 11],
        burstThrottlingDetected: false,
        telemetry: finalTelemetry,
        bufferbloat: bb,
        experience: scorer.score(
          downloadMbps: dl,
          uploadMbps: dl / 4,
          idlePingMs: 20,
          jitterMs: 3,
          packetLossPercent: 0,
          bufferbloat: bb,
        ),
        diagnosis: doctor.diagnose(
          downloadMbps: dl,
          uploadMbps: dl / 4,
          idlePingMs: 20,
          jitterMs: 3,
          packetLossPercent: 0,
          burstThrottlingDetected: false,
          bufferbloat: bb,
          telemetry: finalTelemetry,
        ),
      );
    }

    test('calculates morning vs peak evening delta and ISP ranking', () {
      final results = [
        makeResult(
          id: '1',
          time: DateTime(2026, 12, 30, 9, 0),
          dl: 100,
          isp: 'WE Telecom Egypt',
        ),
        makeResult(
          id: '2',
          time: DateTime(2026, 12, 30, 21, 0),
          dl: 60,
          isp: 'WE Telecom Egypt',
        ),
        makeResult(
          id: '3',
          time: DateTime(2026, 12, 30, 14, 0),
          dl: 45,
          isp: 'Vodafone 4G',
        ),
      ];

      final delta = aggregator.peakVsMorningDeltaPercent(results);
      expect(delta, closeTo(-40.0, 0.01));

      final isps = aggregator.groupByIsp(results);
      expect(isps.first.ispName, equals('WE Telecom Egypt'));
      expect(isps.first.avgDownloadMbps, equals(80.0));
      expect(isps.last.ispName, equals('Vodafone 4G'));
    });

    test('serializes and deserializes SpeedTestResult cleanly', () {
      final r = makeResult(
        id: 'ser_1',
        time: DateTime(2026, 12, 30, 10, 30),
        dl: 72.5,
        isp: 'Orange Egypt',
      );
      final roundtrip = SpeedTestResult.fromSqlRow(r.toSqlRow());
      expect(roundtrip.id, equals('ser_1'));
      expect(roundtrip.downloadMbps, equals(72.5));
      expect(roundtrip.telemetry.ispName, equals('Orange Egypt'));
      expect(roundtrip.bufferbloat.grade, equals(r.bufferbloat.grade));
    });
  });

  group('AppUpdaterService', () {
    test('compares semantic versions accurately', () {
      expect(AppUpdaterService.isNewerVersion('1.1.0', '1.0.0'), isTrue);
      expect(AppUpdaterService.isNewerVersion('v2.0.0', '1.9.9'), isTrue);
      expect(AppUpdaterService.isNewerVersion('1.0.0', '1.0.0'), isFalse);
      expect(AppUpdaterService.isNewerVersion('0.9.9', '1.0.0'), isFalse);
    });
  });
}
