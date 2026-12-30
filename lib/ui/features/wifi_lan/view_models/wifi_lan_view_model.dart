import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:netpulse/data/services/device_network_service.dart';
import 'package:netpulse/data/services/lan_scanner_service.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';
import 'package:netpulse/domain/models/wifi_telemetry.dart';

class WifiLanViewModel extends ChangeNotifier {
  WifiLanViewModel({
    required this._networkService,
    required this._lanScannerService,
  });

  final DeviceNetworkService _networkService;
  final LanScannerService _lanScannerService;

  bool _disposed = false;
  Timer? _livePollingTimer;
  StreamSubscription<({double progress, List<LanDevice> devices})>? _scanSub;

  WifiTelemetry? _telemetry;
  final List<int> _rssiHistory = [];
  bool _liveSignalPolling = false;
  bool _isScanningLan = false;
  double _scanProgress = 0;
  List<LanDevice> _devices = const [];

  WifiTelemetry? get telemetry => _telemetry;
  List<int> get rssiHistory => List.unmodifiable(_rssiHistory);
  bool get liveSignalPolling => _liveSignalPolling;
  bool get isScanningLan => _isScanningLan;
  double get scanProgress => _scanProgress;
  List<LanDevice> get devices => _devices;

  Future<void> refreshWifiTelemetry() async {
    try {
      final t = await _networkService.collectTelemetry(
        includePublicLookup: false,
      );
      if (_disposed) return;
      _telemetry = t;
      if (t.rssiDbm != null) {
        _rssiHistory.add(t.rssiDbm!);
        if (_rssiHistory.length > 30) {
          _rssiHistory.removeAt(0);
        }
      }
      _safeNotify();
    } catch (_) {}
  }

  Future<void> requestPermissions() async {
    await _networkService.requestWifiPermissions();
    await refreshWifiTelemetry();
  }

  void toggleLiveSignalPolling(bool enabled) {
    _liveSignalPolling = enabled;
    _livePollingTimer?.cancel();
    _livePollingTimer = null;
    if (enabled) {
      unawaited(refreshWifiTelemetry());
      _livePollingTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        unawaited(refreshWifiTelemetry());
      });
    }
    _safeNotify();
  }

  Future<void> startLanScan() async {
    if (_isScanningLan) return;
    _isScanningLan = true;
    _scanProgress = 0;
    _devices = const [];
    _safeNotify();

    await refreshWifiTelemetry();
    if (_disposed) return;

    final localIp = _telemetry?.localIp;
    final gatewayIp = _telemetry?.gatewayIp;

    _scanSub = _lanScannerService
        .scanSubnet(localIp: localIp, gatewayIp: gatewayIp)
        .listen(
      (event) {
        if (_disposed) return;
        _scanProgress = event.progress;
        _devices = event.devices;
        _safeNotify();
      },
      onDone: () {
        if (_disposed) return;
        _isScanningLan = false;
        _scanProgress = 1.0;
        _safeNotify();
      },
      onError: (_) {
        if (_disposed) return;
        _isScanningLan = false;
        _safeNotify();
      },
    );
  }

  void stopLanScan() {
    _lanScannerService.cancel();
    _scanSub?.cancel();
    _scanSub = null;
    _isScanningLan = false;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _livePollingTimer?.cancel();
    _lanScannerService.cancel();
    _scanSub?.cancel();
    super.dispose();
  }
}
