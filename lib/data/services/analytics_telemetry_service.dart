import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AnalyticsTelemetryService {
  AnalyticsTelemetryService({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel('com.abuhaiba.testspeed/app_updater');

  final MethodChannel _channel;

  Future<void> logEvent(
    String name, {
    Map<String, Object?> params = const {},
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('logAnalyticsEvent', {
        'name': name,
        'params': params,
      });
    } catch (_) {
      // Safe no-op in tests or when google-services.json is absent.
    }
  }
}
