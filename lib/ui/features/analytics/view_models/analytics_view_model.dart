import 'package:material_ui/material_ui.dart';

import 'package:netpulse/data/repositories/history_repository.dart';
import 'package:netpulse/data/services/cloud_sync_service.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';
import 'package:netpulse/domain/models/speed_test_result.dart';
import 'package:netpulse/domain/use_cases/analytics_aggregator.dart';
import 'package:netpulse/ui/features/settings/view_models/settings_view_model.dart';

enum HistoryFilter { all, scheduled, eco }

class AnalyticsViewModel extends ChangeNotifier {
  AnalyticsViewModel({
    required this._historyRepository,
    required this._cloudSyncService,
    required this._settingsViewModel,
    this._aggregator = const AnalyticsAggregator(),
  });

  final HistoryRepository _historyRepository;
  final CloudSyncService _cloudSyncService;
  final SettingsViewModel _settingsViewModel;
  final AnalyticsAggregator _aggregator;

  bool _disposed = false;
  bool _loading = false;
  HistoryFilter _filter = HistoryFilter.all;
  List<SpeedTestResult> _allResults = const [];
  List<TimeBucketAggregateStats> _timeStats = const [];
  List<IspAggregateStats> _localIspStats = const [];
  List<IspAggregateStats> _communityIspStats = const [];
  double? _peakVsMorningDelta;

  bool get loading => _loading;
  HistoryFilter get filter => _filter;
  List<SpeedTestResult> get allResults => _allResults;
  List<TimeBucketAggregateStats> get timeStats => _timeStats;
  List<IspAggregateStats> get localIspStats => _localIspStats;
  List<IspAggregateStats> get communityIspStats => _communityIspStats;
  double? get peakVsMorningDelta => _peakVsMorningDelta;

  List<SpeedTestResult> get filteredResults {
    switch (_filter) {
      case HistoryFilter.all:
        return _allResults;
      case HistoryFilter.scheduled:
        return _allResults.where((r) => r.isScheduled).toList();
      case HistoryFilter.eco:
        return _allResults.where((r) => r.mode.name == 'eco').toList();
    }
  }

  void setFilter(HistoryFilter f) {
    _filter = f;
    _safeNotify();
  }

  Future<void> load() async {
    _loading = true;
    _safeNotify();

    try {
      final results = await _historyRepository.getAllResults();
      if (_disposed) return;
      _allResults = results;
      _timeStats = _aggregator.groupByTimeBucket(results);
      _localIspStats = _aggregator.groupByIsp(results);
      _peakVsMorningDelta = _aggregator.peakVsMorningDeltaPercent(results);

      final s = _settingsViewModel.settings;
      if (s.cloudSyncEnabled && s.cloudBackendUrl.isNotEmpty) {
        _communityIspStats = await _cloudSyncService.fetchCommunityIspStats(
          backendBaseUrl: s.cloudBackendUrl,
        );
      } else {
        _communityIspStats = const [];
      }
    } finally {
      _loading = false;
      _safeNotify();
    }
  }

  Future<void> deleteResult(String id) async {
    await _historyRepository.deleteResult(id);
    await load();
  }

  Future<void> clearAll() async {
    await _historyRepository.clearAll();
    await load();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
