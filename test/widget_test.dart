import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netpulse/data/repositories/history_repository.dart';
import 'package:netpulse/data/repositories/settings_repository.dart';
import 'package:netpulse/data/services/app_updater_service.dart';
import 'package:netpulse/data/services/background_scheduler_service.dart';
import 'package:netpulse/data/services/cloud_sync_service.dart';
import 'package:netpulse/data/services/database_service.dart';
import 'package:netpulse/data/services/device_network_service.dart';
import 'package:netpulse/domain/models/speed_test_result.dart';
import 'package:netpulse/domain/models/wifi_telemetry.dart';
import 'package:netpulse/main.dart';
import 'package:netpulse/ui/features/settings/views/settings_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDeviceNetworkService extends DeviceNetworkService {
  @override
  Future<WifiTelemetry> collectTelemetry({
    bool includePublicLookup = true,
  }) async {
    return const WifiTelemetry(
      connectionType: 'wifi',
      ssid: 'FiberHome_5G',
      rssiDbm: -53,
      signalPercent: 94,
      band: '5 GHz',
      channel: 36,
      linkSpeedMbps: 866,
      wifiStandard: 'Wi-Fi 6 (802.11ax)',
      localIp: '192.168.1.24',
      gatewayIp: '192.168.1.1',
      dnsServers: ['192.168.1.1'],
      ispName: 'Telecom Egypt',
      publicIp: '41.40.10.2',
      permissionGranted: true,
    );
  }
}

class _FakeAppUpdaterService extends AppUpdaterService {
  @override
  Future<String> getCurrentVersion() async => '1.0.0';

  @override
  Future<AppUpdateInfo?> checkForUpdate({String? currentVersion}) async {
    return const AppUpdateInfo(
      versionName: '1.1.0',
      releaseTitle: 'ABU HAIBA TEST SPEED v1.1.0',
      releaseNotes: 'تحسين قياس سرعة الرفع',
      downloadUrl: 'https://example.com/app-release.apk',
      assetName: 'app-release.apk',
      assetSizeBytes: 50000000,
      htmlUrl: 'https://github.com/prancw2015/abu-haiba-test-speed/releases/tag/v1.1.0',
    );
  }
}

class _InMemoryHistoryRepository extends HistoryRepository {
  _InMemoryHistoryRepository()
      : super(databaseService: DatabaseService(customPath: 'unused'));

  final List<SpeedTestResult> _items = [];

  @override
  Future<void> saveResult(SpeedTestResult result) async {
    _items.removeWhere((e) => e.id == result.id);
    _items.insert(0, result);
  }

  @override
  Future<List<SpeedTestResult>> getAllResults({int limit = 200}) async {
    return List<SpeedTestResult>.from(_items.take(limit));
  }

  @override
  Future<void> markSynced(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(syncedToCloud: true);
    }
  }

  @override
  Future<void> deleteResult(String id) async {
    _items.removeWhere((e) => e.id == id);
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
  }
}

void main() {
  testWidgets(
      'Abu Haiba Test Speed renders 5 tabs, Eco cap, In-App Updater, and language switch',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final historyRepo = _InMemoryHistoryRepository();

    await tester.pumpWidget(
      NetPulseApp(
        historyRepository: historyRepo,
        settingsRepository: SettingsRepository(),
        schedulerService: BackgroundSchedulerService(),
        networkService: _FakeDeviceNetworkService(),
        cloudSyncService: CloudSyncService(),
        updaterService: _FakeAppUpdaterService(),
        checkUpdateOnLaunch: false,
      ),
    );

    await tester.pumpAndSettle();

    // Default Arabic localization
    expect(find.text('أبوهيبه لقياس السرعة'), findsOneWidget);
    expect(find.text('من عائلة تطبيقات أبوهيبه'), findsOneWidget);
    expect(find.text('ابدأ قياس السرعة'), findsOneWidget);

    // Toggle Eco Saver mode
    await tester.tap(find.text('توفير الباقة'));
    await tester.pumpAndSettle();
    expect(find.textContaining('15'), findsWidgets);

    // Navigate to Diagnostics tab
    await tester.tap(find.text('التشخيص'));
    await tester.pumpAndSettle();
    expect(find.text('بدء المراقبة (60 ث)'), findsOneWidget);

    // Navigate to Wi-Fi & LAN tab
    await tester.tap(find.text('الراوتر'));
    await tester.pumpAndSettle();
    expect(find.textContaining('-53 dBm'), findsWidgets);

    // Navigate to Schedule & Settings tab and test In-App Updater
    await tester.tap(find.text('الجدولة'));
    await tester.pumpAndSettle();
    expect(find.text('تحديث التطبيق أونلاين'), findsOneWidget);
    await tester.tap(find.text('التحقق من وجود تحديثات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1.1.0'), findsWidgets);

    // Switch language to English
    final settingsScrollable = find.descendant(
      of: find.byType(SettingsView),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axis == Axis.vertical,
      ),
    );
    await tester.scrollUntilVisible(
      find.text('English'),
      300.0,
      scrollable: settingsScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Abu Haiba Test Speed'), findsOneWidget);
    expect(find.text('Abu Haiba Apps Family'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Online App Update'),
      -300.0,
      scrollable: settingsScrollable,
    );
    expect(find.text('Online App Update'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Automatic Test Scheduler'),
      300.0,
      scrollable: settingsScrollable,
    );
    expect(find.text('Automatic Test Scheduler'), findsOneWidget);
  });
}
