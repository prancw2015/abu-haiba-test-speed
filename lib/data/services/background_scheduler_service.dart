import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../../domain/models/diagnostic_models.dart';
import '../../domain/models/speed_test_result.dart';
import '../../domain/models/test_mode.dart';
import '../repositories/history_repository.dart';
import '../repositories/settings_repository.dart';
import 'cloud_sync_service.dart';
import 'database_service.dart';
import 'device_network_service.dart';
import 'speed_test_engine.dart';

const String kScheduledSpeedTestTaskId = 'com.netpulse.speedtest.periodicCheck';
const String kScheduledSpeedTestTaskName = 'periodicSpeedCheck';

@pragma('vm:entry-point')
void netPulseCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      final settingsRepo = SettingsRepository();
      final schedule = await settingsRepo.loadSchedule();
      if (!schedule.enabled) return true;

      if (BackgroundSchedulerService.isWithinQuietHours(
        schedule,
        DateTime.now(),
      )) {
        return true;
      }

      final appSettings = await settingsRepo.loadSettings();
      await BackgroundSchedulerService.executeScheduledTest(
        schedule: schedule,
        settings: appSettings,
        settingsRepository: settingsRepo,
      );
      return true;
    } catch (_) {
      return false;
    }
  });
}

class BackgroundSchedulerService {
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      await Workmanager().initialize(netPulseCallbackDispatcher);
      _initialized = true;
    }
  }

  Future<void> syncSchedule(ScheduleConfig config) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
    await initialize();

    if (!config.enabled) {
      await Workmanager().cancelByUniqueName(kScheduledSpeedTestTaskId);
      return;
    }

    final networkType =
        config.wifiOnly ? NetworkType.unmetered : NetworkType.connected;

    await Workmanager().registerPeriodicTask(
      kScheduledSpeedTestTaskId,
      kScheduledSpeedTestTaskName,
      frequency: Duration(hours: config.intervalHours.clamp(1, 24)),
      constraints: Constraints(networkType: networkType),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );
  }

  static bool isWithinQuietHours(ScheduleConfig schedule, DateTime now) {
    if (!schedule.quietHoursEnabled) return false;
    final h = now.hour;
    final start = schedule.quietStartHour;
    final end = schedule.quietEndHour;
    if (start == end) return false;
    if (start < end) {
      return h >= start && h < end;
    }
    return h >= start || h < end;
  }

  static Future<SpeedTestResult?> executeScheduledTest({
    required ScheduleConfig schedule,
    required AppSettings settings,
    required SettingsRepository settingsRepository,
    HistoryRepository? historyRepository,
  }) async {
    final networkService = DeviceNetworkService();
    final telemetry = await networkService.collectTelemetry(
      includePublicLookup: true,
    );

    if (!telemetry.isConnected) return null;
    if (schedule.wifiOnly && !telemetry.isWifi) return null;

    final servers = SpeedTestEngine.defaultServers(settings.customServerBaseUrl);
    final selected = servers.firstWhere(
      (s) => s.id == settings.selectedServerId,
      orElse: () => servers.first,
    );

    final engine = SpeedTestEngine();
    var result = await engine.runTest(
      mode: schedule.ecoModeOnly ? SpeedTestMode.eco : SpeedTestMode.standard,
      server: selected,
      telemetry: telemetry,
      ecoCapMb: schedule.ecoCapMb,
      isScheduled: true,
    );

    final dbService = DatabaseService();
    final repo =
        historyRepository ?? HistoryRepository(databaseService: dbService);
    await repo.saveResult(result);

    if (settings.cloudSyncEnabled && settings.cloudBackendUrl.isNotEmpty) {
      final synced = await CloudSyncService().submitAnonymizedResult(
        backendBaseUrl: settings.cloudBackendUrl,
        result: result,
      );
      if (synced) {
        await repo.markSynced(result.id);
        result = result.copyWith(syncedToCloud: true);
      }
    }

    await settingsRepository.saveSchedule(
      schedule.copyWith(lastRunAt: DateTime.now()),
    );

    if (historyRepository == null) {
      await dbService.close();
    }
    return result;
  }
}
