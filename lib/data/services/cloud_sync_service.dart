import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/diagnostic_models.dart';
import '../../domain/models/speed_test_result.dart';

class CloudSyncService {
  CloudSyncService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  Future<bool> submitAnonymizedResult({
    required String backendBaseUrl,
    required SpeedTestResult result,
  }) async {
    final base = backendBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) return false;

    try {
      final uri = Uri.parse('$base/api/isp-stats');
      final resp = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'ispName': result.telemetry.ispName ??
                  result.telemetry.displayNetworkLabel,
              'city': result.telemetry.city ?? 'Unknown',
              'country': result.telemetry.country ?? 'Unknown',
              'connectionType': result.telemetry.connectionType,
              'timeBucket': result.timeBucket.name,
              'downloadMbps': result.downloadMbps,
              'uploadMbps': result.uploadMbps,
              'idlePingMs': result.idlePingMs,
              'jitterMs': result.jitterMs,
              'bufferbloatDeltaMs': result.bufferbloat.maxDeltaMs,
              'timestamp': result.timestamp.toUtc().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 6));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<List<IspAggregateStats>> fetchCommunityIspStats({
    required String backendBaseUrl,
  }) async {
    final base = backendBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) return const [];

    try {
      final uri = Uri.parse('$base/api/isp-stats');
      final resp =
          await _httpClient.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
        final items = decoded['isps'] as List<dynamic>? ?? const [];
        return items
            .whereType<Map<String, dynamic>>()
            .map(IspAggregateStats.fromJson)
            .toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }
}
