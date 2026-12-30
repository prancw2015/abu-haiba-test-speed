import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:netpulse/data/services/device_network_service.dart';
import 'package:netpulse/data/services/dns_benchmark_service.dart';
import 'package:netpulse/data/services/stability_monitor_service.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';

class DiagnosticsViewModel extends ChangeNotifier {
  DiagnosticsViewModel({
    required this._stabilityService,
    required this._dnsService,
    required this._networkService,
  });

  final StabilityMonitorService _stabilityService;
  final DnsBenchmarkService _dnsService;
  final DeviceNetworkService _networkService;

  bool _disposed = false;
  StreamSubscription<StabilitySessionReport>? _monitorSub;

  bool _isMonitoring = false;
  StabilitySessionReport? _stabilityReport;

  bool _isBenchmarkingDns = false;
  List<DnsBenchmarkResult> _dnsResults = const [];

  bool _isPingingGames = false;
  List<GameServerPingResult> _gameResults = const [];

  bool get isMonitoring => _isMonitoring;
  StabilitySessionReport? get stabilityReport => _stabilityReport;

  bool get isBenchmarkingDns => _isBenchmarkingDns;
  List<DnsBenchmarkResult> get dnsResults => _dnsResults;

  bool get isPingingGames => _isPingingGames;
  List<GameServerPingResult> get gameResults => _gameResults;

  void startStabilityMonitor() {
    if (_isMonitoring) return;
    _isMonitoring = true;
    _stabilityReport = null;
    _safeNotify();

    _monitorSub = _stabilityService
        .monitor(duration: const Duration(seconds: 60))
        .listen(
      (report) {
        if (_disposed) return;
        _stabilityReport = report;
        _safeNotify();
      },
      onDone: () {
        if (_disposed) return;
        _isMonitoring = false;
        _safeNotify();
      },
      onError: (_) {
        if (_disposed) return;
        _isMonitoring = false;
        _safeNotify();
      },
    );
  }

  void stopStabilityMonitor() {
    _stabilityService.stop();
    _monitorSub?.cancel();
    _monitorSub = null;
    _isMonitoring = false;
    _safeNotify();
  }

  Future<void> runDnsBenchmark() async {
    if (_isBenchmarkingDns) return;
    _isBenchmarkingDns = true;
    _safeNotify();

    try {
      final telemetry =
          await _networkService.collectTelemetry(includePublicLookup: false);
      final results = await _dnsService.benchmarkDns(
        systemDnsServers: telemetry.dnsServers,
      );
      if (!_disposed) {
        _dnsResults = results;
      }
    } finally {
      _isBenchmarkingDns = false;
      _safeNotify();
    }
  }

  Future<void> runGameServerPing() async {
    if (_isPingingGames) return;
    _isPingingGames = true;
    _safeNotify();

    try {
      final results = await _dnsService.benchmarkGameServers();
      if (!_disposed) {
        _gameResults = results;
      }
    } finally {
      _isPingingGames = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stabilityService.stop();
    _monitorSub?.cancel();
    super.dispose();
  }
}
