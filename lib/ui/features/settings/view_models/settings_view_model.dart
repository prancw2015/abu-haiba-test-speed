import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:netpulse/data/repositories/history_repository.dart';
import 'package:netpulse/data/repositories/settings_repository.dart';
import 'package:netpulse/data/services/analytics_telemetry_service.dart';
import 'package:netpulse/data/services/app_updater_service.dart';
import 'package:netpulse/data/services/background_scheduler_service.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this._settingsRepository,
    required this._schedulerService,
    required this._historyRepository,
    AppUpdaterService? updaterService,
    AnalyticsTelemetryService? telemetryService,
    this.onHistoryUpdated,
  })  : _updaterService = updaterService ?? AppUpdaterService(),
        _telemetryService = telemetryService ?? AnalyticsTelemetryService();

  final SettingsRepository _settingsRepository;
  final BackgroundSchedulerService _schedulerService;
  final HistoryRepository _historyRepository;
  final AppUpdaterService _updaterService;
  final AnalyticsTelemetryService _telemetryService;
  final VoidCallback? onHistoryUpdated;

  bool _disposed = false;
  AppSettings _settings = const AppSettings();
  ScheduleConfig _schedule = const ScheduleConfig();
  bool _runningScheduledNow = false;
  String? _statusMessage;

  // In-App Updater state
  String _currentVersion = '1.0.0';
  UpdateStatus _updateStatus = UpdateStatus.idle;
  AppUpdateInfo? _availableUpdate;
  double _downloadProgress = 0;
  String _downloadDetail = '';
  String? _readyApkPath;
  String? _updateError;
  StreamSubscription<UpdateProgressEvent>? _progressSub;

  AppSettings get settings => _settings;
  ScheduleConfig get schedule => _schedule;
  bool get runningScheduledNow => _runningScheduledNow;
  String? get statusMessage => _statusMessage;

  String get currentVersion => _currentVersion;
  UpdateStatus get updateStatus => _updateStatus;
  AppUpdateInfo? get availableUpdate => _availableUpdate;
  double get downloadProgress => _downloadProgress;
  String get downloadDetail => _downloadDetail;
  String? get readyApkPath => _readyApkPath;
  String? get updateError => _updateError;

  Future<void> load() async {
    _settings = await _settingsRepository.loadSettings();
    _schedule = await _settingsRepository.loadSchedule();
    _currentVersion = await _updaterService.getCurrentVersion();
    if (_schedule.enabled) {
      await _schedulerService.syncSchedule(_schedule);
    }
    _safeNotify();
  }

  Future<void> checkForUpdate({bool silentIfUpToDate = false}) async {
    if (_updateStatus == UpdateStatus.checking ||
        _updateStatus == UpdateStatus.downloading) {
      return;
    }
    _updateStatus = UpdateStatus.checking;
    _updateError = null;
    _safeNotify();

    try {
      final info = await _updaterService.checkForUpdate(
        currentVersion: _currentVersion,
      );
      if (_disposed) return;
      unawaited(
        _telemetryService.logEvent(
          'app_update_checked',
          params: {
            'has_update': info != null,
            'remote_version': info?.versionName ?? _currentVersion,
          },
        ),
      );
      if (info == null) {
        _availableUpdate = null;
        _updateStatus =
            silentIfUpToDate ? UpdateStatus.idle : UpdateStatus.upToDate;
      } else {
        _availableUpdate = info;
        final cached = await _updaterService.getCachedApkPath(info);
        if (cached != null) {
          _readyApkPath = cached;
          _updateStatus = UpdateStatus.readyToInstall;
        } else {
          _updateStatus = UpdateStatus.available;
        }
      }
    } catch (e) {
      if (_disposed) return;
      if (silentIfUpToDate) {
        _updateStatus = UpdateStatus.idle;
      } else {
        _updateStatus = UpdateStatus.error;
        _updateError = e.toString().replaceFirst('Bad state: ', '');
      }
    }
    _safeNotify();
  }

  Future<void> startAppUpdate() async {
    final info = _availableUpdate;
    if (info == null) return;

    _updateStatus = UpdateStatus.downloading;
    _downloadProgress = 0;
    _downloadDetail = '0%...';
    _updateError = null;
    _safeNotify();

    await _progressSub?.cancel();
    _progressSub = _updaterService.progressStream.listen((event) {
      if (_disposed) return;
      if (event.status == 'downloading') {
        _updateStatus = UpdateStatus.downloading;
        _downloadProgress = event.progress;
        _downloadDetail = event.detail;
      } else if (event.status == 'ready') {
        _readyApkPath = event.filePath;
        _downloadProgress = 100;
        _updateStatus = UpdateStatus.readyToInstall;
      } else if (event.status == 'error') {
        _updateStatus = UpdateStatus.error;
        _updateError = event.error;
      }
      _safeNotify();
    });

    try {
      await _updaterService.startDownloadAndInstall(info);
    } catch (e) {
      if (_disposed) return;
      _updateStatus = UpdateStatus.error;
      _updateError = e.toString();
      _safeNotify();
    }
  }

  Future<void> cancelAppUpdate() async {
    await _updaterService.cancelDownload();
    _updateStatus = _availableUpdate != null
        ? UpdateStatus.available
        : UpdateStatus.idle;
    _downloadProgress = 0;
    _downloadDetail = '';
    _safeNotify();
  }

  Future<void> installReadyUpdate() async {
    final path = _readyApkPath;
    if (path == null) return;
    await _updaterService.launchApkInstaller(path);
  }

  Future<void> setLocale(String localeCode) async {
    _settings = _settings.copyWith(localeCode: localeCode);
    await _settingsRepository.saveSettings(_settings);
    _safeNotify();
  }

  Future<void> setThemeMode(String mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    await _settingsRepository.saveSettings(_settings);
    _safeNotify();
  }

  Future<void> setEcoCapMb(int capMb) async {
    _settings = _settings.copyWith(ecoCapMb: capMb);
    await _settingsRepository.saveSettings(_settings);
    _safeNotify();
  }

  Future<void> updateSelectedServer(String serverId) async {
    _settings = _settings.copyWith(selectedServerId: serverId);
    await _settingsRepository.saveSettings(_settings);
    _safeNotify();
  }

  Future<void> setCustomServerUrl(String url) async {
    _settings = _settings.copyWith(customServerBaseUrl: url.trim());
    await _settingsRepository.saveSettings(_settings);
    _safeNotify();
  }

  Future<void> setCloudSync({bool? enabled, String? url}) async {
    _settings = _settings.copyWith(
      cloudSyncEnabled: enabled ?? _settings.cloudSyncEnabled,
      cloudBackendUrl: url?.trim() ?? _settings.cloudBackendUrl,
    );
    await _settingsRepository.saveSettings(_settings);
    _safeNotify();
  }

  Future<void> updateSchedule(ScheduleConfig next) async {
    _schedule = next;
    await _settingsRepository.saveSchedule(_schedule);
    await _schedulerService.syncSchedule(_schedule);
    _safeNotify();
  }

  Future<void> runScheduledCheckNow() async {
    if (_runningScheduledNow) return;
    _runningScheduledNow = true;
    _statusMessage = null;
    _safeNotify();

    try {
      final result = await BackgroundSchedulerService.executeScheduledTest(
        schedule: _schedule,
        settings: _settings,
        settingsRepository: _settingsRepository,
        historyRepository: _historyRepository,
      );
      _schedule = await _settingsRepository.loadSchedule();
      if (result == null) {
        _statusMessage = _settings.localeCode == 'ar'
            ? 'تم التخطي: لا يوجد اتصال أو الشرط يتطلب Wi-Fi.'
            : 'Skipped: no connection or Wi-Fi-only constraint active.';
      } else {
        _statusMessage = _settings.localeCode == 'ar'
            ? 'تم تنفيذ وحفظ الفحص المجدول (${result.downloadMbps.toStringAsFixed(1)} Mbps).'
            : 'Scheduled check saved (${result.downloadMbps.toStringAsFixed(1)} Mbps).';
        onHistoryUpdated?.call();
      }
    } catch (e) {
      _statusMessage = e.toString();
    } finally {
      _runningScheduledNow = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_progressSub?.cancel());
    super.dispose();
  }
}
