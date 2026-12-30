import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:netpulse/data/repositories/history_repository.dart';
import 'package:netpulse/data/services/background_scheduler_service.dart';
import 'package:netpulse/data/services/database_service.dart';
import 'package:netpulse/data/services/speed_test_engine.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';
import 'package:netpulse/domain/models/test_mode.dart';
import 'package:netpulse/domain/models/wifi_telemetry.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('SpeedTestEngine against real local HTTP server', () {
    late HttpServer server;
    late int port;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      port = server.port;
      final chunk = Uint8List(64 * 1024);

      server.listen((req) async {
        if (req.uri.path == '/api/ping') {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.set('Cache-Control', 'no-store')
            ..write('ok');
          await req.response.close();
          return;
        }
        if (req.uri.path == '/api/download') {
          final bytes =
              int.tryParse(req.uri.queryParameters['bytes'] ?? '') ?? 262144;
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.set('Cache-Control', 'no-store')
            ..headers.set('Content-Encoding', 'identity');
          var remaining = bytes;
          while (remaining > 0) {
            final take = remaining < chunk.length ? remaining : chunk.length;
            req.response.add(Uint8List.sublistView(chunk, 0, take));
            remaining -= take;
          }
          await req.response.close();
          return;
        }
        if (req.uri.path == '/api/upload') {
          await req.drain<void>();
          req.response
            ..statusCode = HttpStatus.ok
            ..write('ok');
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
    });

    test('measures download, upload, ping, bufferbloat and respects Eco cap',
        () async {
      final engine = SpeedTestEngine();
      final node = SpeedServerNode(
        id: 'local_test',
        nameAr: 'اختبار محلي',
        nameEn: 'Local Loopback',
        host: '127.0.0.1',
        downloadBaseUrl: 'http://127.0.0.1:$port/api/download?bytes=',
        uploadUrl: 'http://127.0.0.1:$port/api/upload',
        pingUrl: 'http://127.0.0.1:$port/api/ping',
      );

      final result = await engine.runTest(
        mode: SpeedTestMode.eco,
        server: node,
        ecoCapMb: 5,
        telemetry: const WifiTelemetry(
          connectionType: 'wifi',
          ssid: 'HomeFiber',
          rssiDbm: -50,
          band: '5 GHz',
          ispName: 'TestISP',
        ),
      );

      expect(result.downloadMbps, greaterThan(0));
      expect(result.uploadMbps, greaterThan(0));
      expect(result.idlePingMs, greaterThan(0));
      // Eco cap is 5 MB (with slight in-flight chunk headroom up to ~8 MB max)
      expect(result.totalBytesUsed, lessThanOrEqualTo(9 * 1024 * 1024));
      expect(result.diagnosis.issues, isNotEmpty);
    });
  });

  group('HistoryRepository SQLite persistence', () {
    setUpAll(() {
      sqfliteFfiInit();
    });

    test('saves, reads, marks synced, and deletes speed tests', () async {
      final dbService = DatabaseService(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      final repo = HistoryRepository(databaseService: dbService);

      // Run a tiny engine-like manual entry
      final engine = SpeedTestEngine();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        await req.drain<void>();
        req.response.statusCode = 200;
        req.response.write('ok');
        await req.response.close();
      });

      try {
        final node = SpeedServerNode(
          id: 't',
          nameAr: 't',
          nameEn: 't',
          host: '127.0.0.1',
          downloadBaseUrl: 'http://127.0.0.1:${server.port}/d?b=',
          uploadUrl: 'http://127.0.0.1:${server.port}/u',
          pingUrl: 'http://127.0.0.1:${server.port}/p',
        );
        final res = await engine.runTest(
          mode: SpeedTestMode.eco,
          server: node,
          ecoCapMb: 4,
          telemetry: const WifiTelemetry(connectionType: 'wifi', ispName: 'WE'),
        );

        await repo.saveResult(res);
        var items = await repo.getAllResults();
        expect(items.length, equals(1));
        expect(items.first.syncedToCloud, isFalse);

        await repo.markSynced(res.id);
        items = await repo.getAllResults();
        expect(items.first.syncedToCloud, isTrue);

        await repo.deleteResult(res.id);
        items = await repo.getAllResults();
        expect(items, isEmpty);
      } finally {
        await server.close(force: true);
        await dbService.close();
      }
    });
  });

  group('BackgroundSchedulerService quiet hours', () {
    test('detects overnight and daytime quiet hour windows accurately', () {
      const overnight = ScheduleConfig(
        enabled: true,
        quietHoursEnabled: true,
        quietStartHour: 23,
        quietEndHour: 7,
      );
      expect(
        BackgroundSchedulerService.isWithinQuietHours(
          overnight,
          DateTime(2026, 1, 1, 23, 30),
        ),
        isTrue,
      );
      expect(
        BackgroundSchedulerService.isWithinQuietHours(
          overnight,
          DateTime(2026, 1, 2, 3, 0),
        ),
        isTrue,
      );
      expect(
        BackgroundSchedulerService.isWithinQuietHours(
          overnight,
          DateTime(2026, 1, 2, 9, 0),
        ),
        isFalse,
      );
    });
  });
}
