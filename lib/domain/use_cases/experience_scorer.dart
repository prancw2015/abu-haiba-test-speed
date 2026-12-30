import 'dart:math' as math;

import '../models/bufferbloat_report.dart';
import '../models/experience_score.dart';
import '../models/test_mode.dart';

class ExperienceScorer {
  const ExperienceScorer();

  ExperienceScore score({
    required double downloadMbps,
    required double uploadMbps,
    required double idlePingMs,
    required double jitterMs,
    required double packetLossPercent,
    required BufferbloatReport bufferbloat,
  }) {
    final gaming = _scoreGaming(
      idlePingMs: idlePingMs,
      jitterMs: jitterMs,
      packetLossPercent: packetLossPercent,
      bufferbloat: bufferbloat,
      downloadMbps: downloadMbps,
      uploadMbps: uploadMbps,
    );

    final videoCalls = _scoreVideoCalls(
      downloadMbps: downloadMbps,
      uploadMbps: uploadMbps,
      jitterMs: jitterMs,
      packetLossPercent: packetLossPercent,
      uploadLoadedPingMs: bufferbloat.uploadLoadedPingMs,
    );

    final streaming = _scoreStreaming(
      downloadMbps: downloadMbps,
      packetLossPercent: packetLossPercent,
      jitterMs: jitterMs,
    );

    final max4k = (downloadMbps / 25.0).floor().clamp(0, 20);
    final max1080p = (downloadMbps / 5.0).floor().clamp(0, 50);
    final overall = ((gaming + videoCalls + streaming) / 3).round().clamp(0, 100);

    return ExperienceScore(
      gamingScore: gaming,
      gamingRating: _ratingFromScore(gaming),
      videoCallScore: videoCalls,
      videoCallRating: _ratingFromScore(videoCalls),
      streamingScore: streaming,
      streamingRating: _ratingFromScore(streaming),
      max4kStreams: max4k,
      max1080pStreams: max1080p,
      overallScore: overall,
    );
  }

  int _scoreGaming({
    required double idlePingMs,
    required double jitterMs,
    required double packetLossPercent,
    required BufferbloatReport bufferbloat,
    required double downloadMbps,
    required double uploadMbps,
  }) {
    var score = 100.0;
    if (idlePingMs > 25) {
      score -= math.min(45.0, (idlePingMs - 25) * 0.45);
    }
    if (jitterMs > 5) {
      score -= math.min(25.0, (jitterMs - 5) * 0.9);
    }
    score -= math.min(40.0, packetLossPercent * 14.0);
    switch (bufferbloat.grade) {
      case BufferbloatGrade.aPlus:
        break;
      case BufferbloatGrade.a:
        score -= 4;
      case BufferbloatGrade.b:
        score -= 10;
      case BufferbloatGrade.c:
        score -= 20;
      case BufferbloatGrade.d:
        score -= 30;
      case BufferbloatGrade.f:
        score -= 40;
    }
    if (downloadMbps < 5) score -= 12;
    if (uploadMbps < 1.5) score -= 12;
    return score.round().clamp(0, 100);
  }

  int _scoreVideoCalls({
    required double downloadMbps,
    required double uploadMbps,
    required double jitterMs,
    required double packetLossPercent,
    required double uploadLoadedPingMs,
  }) {
    var score = 100.0;
    if (uploadMbps < 10) {
      score -= math.min(45.0, (10 - uploadMbps) * 4.5);
    }
    if (downloadMbps < 10) {
      score -= math.min(25.0, (10 - downloadMbps) * 2.5);
    }
    if (jitterMs > 12) {
      score -= math.min(25.0, (jitterMs - 12) * 0.8);
    }
    score -= math.min(35.0, packetLossPercent * 12.0);
    if (uploadLoadedPingMs > 180) {
      score -= math.min(20.0, (uploadLoadedPingMs - 180) * 0.08);
    }
    return score.round().clamp(0, 100);
  }

  int _scoreStreaming({
    required double downloadMbps,
    required double packetLossPercent,
    required double jitterMs,
  }) {
    var score = 0.0;
    if (downloadMbps >= 50) {
      score = 98;
    } else if (downloadMbps >= 25) {
      score = 84 + ((downloadMbps - 25) / 25) * 14;
    } else if (downloadMbps >= 10) {
      score = 62 + ((downloadMbps - 10) / 15) * 22;
    } else if (downloadMbps >= 5) {
      score = 40 + ((downloadMbps - 5) / 5) * 22;
    } else {
      score = (downloadMbps / 5) * 40;
    }

    score -= math.min(25.0, packetLossPercent * 8.0);
    if (jitterMs > 35) {
      score -= math.min(12.0, (jitterMs - 35) * 0.3);
    }
    return score.round().clamp(0, 100);
  }

  ExperienceRating _ratingFromScore(int score) {
    if (score >= 82) return ExperienceRating.excellent;
    if (score >= 62) return ExperienceRating.good;
    if (score >= 40) return ExperienceRating.fair;
    return ExperienceRating.poor;
  }
}
