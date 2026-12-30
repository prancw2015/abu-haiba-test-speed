import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:netpulse/data/repositories/history_repository.dart';
import 'package:netpulse/data/services/analytics_telemetry_service.dart';
import 'package:netpulse/data/services/cloud_sync_service.dart';
import 'package:netpulse/data/services/device_network_service.dart';
import 'package:netpulse/data/services/speed_test_engine.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';
import 'package:netpulse/domain/models/speed_test_result.dart';
import 'package:netpulse/domain/models/test_mode.dart';
import 'package:netpulse/domain/models/wifi_telemetry.dart';
import 'package:netpulse/ui/features/settings/view_models/settings_view_model.dart';

class SpeedTestViewModel extends ChangeNotifier {
  SpeedTestViewModel({
    required this._engine,
    required this._networkService,
    required this._historyRepository,
    required this._cloudSyncService,
    required this._settingsViewModel,
    AnalyticsTelemetryService? telemetryService,
    this.onResultSaved,
  }) : _telemetryService = telemetryService ?? AnalyticsTelemetryService();

  final SpeedTestEngine _engine;
  final DeviceNetworkService _networkService;
  final HistoryRepository _historyRepository;
  final CloudSyncService _cloudSyncService;
  final SettingsViewModel _settingsViewModel;
  final AnalyticsTelemetryService _telemetryService;
  final VoidCallback? onResultSaved;

  bool _disposed = false;
  SpeedTestMode _mode = SpeedTestMode.standard;
  SpeedTestPhase _phase = SpeedTestPhase.idle;
  WifiTelemetry? _telemetry;
  SpeedTestProgress? _progress;
  SpeedTestResult? _lastResult;
  String? _errorMessage;

  SpeedTestMode get mode => _mode;
  SpeedTestPhase get phase => _phase;
  WifiTelemetry? get telemetry => _telemetry;
  SpeedTestProgress? get progress => _progress;
  SpeedTestResult? get lastResult => _lastResult;
  String? get errorMessage => _errorMessage;

  bool get isRunning =>
      _phase == SpeedTestPhase.probingNetwork ||
      _phase == SpeedTestPhase.pingIdle ||
      _phase == SpeedTestPhase.download ||
      _phase == SpeedTestPhase.upload ||
      _phase == SpeedTestPhase.bufferbloatAnalysis;

  int get ecoCapMb => _settingsViewModel.settings.ecoCapMb;

  List<SpeedServerNode> get availableServers =>
      SpeedTestEngine.defaultServers(
        _settingsViewModel.settings.customServerBaseUrl,
      );

  SpeedServerNode get selectedServer {
    final servers = availableServers;
    return servers.firstWhere(
      (s) => s.id == _settingsViewModel.settings.selectedServerId,
      orElse: () => servers.first,
    );
  }

  Future<void> refreshTelemetry() async {
    try {
      final t = await _networkService.collectTelemetry(includePublicLookup: true);
      if (!_disposed) {
        _telemetry = t;
        notifyListeners();
      }
    } catch (_) {}
  }

  void setMode(SpeedTestMode mode) {
    if (isRunning) return;
    _mode = mode;
    _safeNotify();
  }

  void selectServer(String serverId) {
    if (isRunning) return;
    _settingsViewModel.updateSelectedServer(serverId);
    _safeNotify();
  }

  Future<void> startTest() async {
    if (isRunning) return;
    _errorMessage = null;
    _phase = SpeedTestPhase.probingNetwork;
    _progress = const SpeedTestProgress(
      phase: SpeedTestPhase.probingNetwork,
      currentMbps: 0,
      progressFraction: 0.02,
      bytesUsed: 0,
    );
    _safeNotify();

    try {
      final t = await _networkService.collectTelemetry(
        includePublicLookup: true,
      );
      if (_disposed) return;
      _telemetry = t;

      if (!t.isConnected) {
        _phase = SpeedTestPhase.failed;
        _errorMessage = 'No active internet connection detected.';
        _safeNotify();
        return;
      }

      final result = await _engine.runTest(
        mode: _mode,
        server: selectedServer,
        telemetry: t,
        ecoCapMb: _settingsViewModel.settings.ecoCapMb,
        onProgress: (p) {
          if (_disposed) return;
          _phase = p.phase;
          _progress = p;
          _safeNotify();
        },
      );

      if (_disposed) return;
      _lastResult = result;
      _phase = SpeedTestPhase.completed;

      await _historyRepository.saveResult(result);

      unawaited(
        _telemetryService.logEvent(
          'speed_test_completed',
          params: {
            'mode': _mode.name,
            'connection_type': t.connectionType,
            'bufferbloat_grade': result.bufferbloat.grade.label,
            'download_mbps': result.downloadMbps.round(),
            'upload_mbps': result.uploadMbps.round(),
          },
        ),
      );

      final s = _settingsViewModel.settings;
      if (s.cloudSyncEnabled && s.cloudBackendUrl.isNotEmpty) {
        final synced = await _cloudSyncService.submitAnonymizedResult(
          backendBaseUrl: s.cloudBackendUrl,
          result: result,
        );
        if (synced) {
          await _historyRepository.markSynced(result.id);
          _lastResult = result.copyWith(syncedToCloud: true);
        }
      }

      onResultSaved?.call();
      _safeNotify();
    } catch (e) {
      if (_disposed) return;
      if (e.toString().contains('cancelled')) {
        _phase = SpeedTestPhase.idle;
        _progress = null;
      } else {
        _phase = SpeedTestPhase.failed;
        _errorMessage = e.toString();
      }
      _safeNotify();
    }
  }

  void cancelTest() {
    _engine.cancel();
    _phase = SpeedTestPhase.idle;
    _progress = null;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _engine.cancel();
    super.dispose();
  }
}
