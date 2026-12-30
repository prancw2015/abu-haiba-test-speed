import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/repositories/history_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/analytics_telemetry_service.dart';
import 'data/services/app_updater_service.dart';
import 'data/services/background_scheduler_service.dart';
import 'data/services/cloud_sync_service.dart';
import 'data/services/database_service.dart';
import 'data/services/device_network_service.dart';
import 'data/services/dns_benchmark_service.dart';
import 'data/services/lan_scanner_service.dart';
import 'data/services/speed_test_engine.dart';
import 'data/services/stability_monitor_service.dart';
import 'l10n/app_localizations.dart';
import 'ui/core/theme.dart';
import 'ui/features/analytics/view_models/analytics_view_model.dart';
import 'ui/features/analytics/views/analytics_view.dart';
import 'ui/features/diagnostics/view_models/diagnostics_view_model.dart';
import 'ui/features/diagnostics/views/diagnostics_view.dart';
import 'ui/features/settings/view_models/settings_view_model.dart';
import 'ui/features/settings/views/settings_view.dart';
import 'ui/features/speed_test/view_models/speed_test_view_model.dart';
import 'ui/features/speed_test/views/speed_test_view.dart';
import 'ui/features/wifi_lan/view_models/wifi_lan_view_model.dart';
import 'ui/features/wifi_lan/views/wifi_lan_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final schedulerService = BackgroundSchedulerService();
  try {
    await schedulerService.initialize();
  } catch (_) {}

  final databaseService = DatabaseService();
  final historyRepository = HistoryRepository(databaseService: databaseService);
  final settingsRepository = SettingsRepository();
  final networkService = DeviceNetworkService();
  final cloudSyncService = CloudSyncService();

  runApp(
    NetPulseApp(
      historyRepository: historyRepository,
      settingsRepository: settingsRepository,
      schedulerService: schedulerService,
      networkService: networkService,
      cloudSyncService: cloudSyncService,
    ),
  );
}

class NetPulseApp extends StatefulWidget {
  const NetPulseApp({
    super.key,
    required this.historyRepository,
    required this.settingsRepository,
    required this.schedulerService,
    required this.networkService,
    required this.cloudSyncService,
    this.speedTestEngine,
    this.stabilityService,
    this.dnsService,
    this.lanScannerService,
    this.updaterService,
    this.telemetryService,
    this.checkUpdateOnLaunch = true,
  });

  final HistoryRepository historyRepository;
  final SettingsRepository settingsRepository;
  final BackgroundSchedulerService schedulerService;
  final DeviceNetworkService networkService;
  final CloudSyncService cloudSyncService;
  final SpeedTestEngine? speedTestEngine;
  final StabilityMonitorService? stabilityService;
  final DnsBenchmarkService? dnsService;
  final LanScannerService? lanScannerService;
  final AppUpdaterService? updaterService;
  final AnalyticsTelemetryService? telemetryService;
  final bool checkUpdateOnLaunch;

  @override
  State<NetPulseApp> createState() => _NetPulseAppState();
}

class _NetPulseAppState extends State<NetPulseApp> {
  late final SettingsViewModel _settingsVm;
  late final AnalyticsViewModel _analyticsVm;
  late final SpeedTestViewModel _speedTestVm;
  late final DiagnosticsViewModel _diagnosticsVm;
  late final WifiLanViewModel _wifiLanVm;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _settingsVm = SettingsViewModel(
      settingsRepository: widget.settingsRepository,
      schedulerService: widget.schedulerService,
      historyRepository: widget.historyRepository,
      updaterService: widget.updaterService,
      telemetryService: widget.telemetryService,
      onHistoryUpdated: () => unawaited(_analyticsVm.load()),
    );
    _analyticsVm = AnalyticsViewModel(
      historyRepository: widget.historyRepository,
      cloudSyncService: widget.cloudSyncService,
      settingsViewModel: _settingsVm,
    );
    _speedTestVm = SpeedTestViewModel(
      engine: widget.speedTestEngine ?? SpeedTestEngine(),
      networkService: widget.networkService,
      historyRepository: widget.historyRepository,
      cloudSyncService: widget.cloudSyncService,
      settingsViewModel: _settingsVm,
      telemetryService: widget.telemetryService,
      onResultSaved: () => unawaited(_analyticsVm.load()),
    );
    _diagnosticsVm = DiagnosticsViewModel(
      stabilityService: widget.stabilityService ?? StabilityMonitorService(),
      dnsService: widget.dnsService ?? const DnsBenchmarkService(),
      networkService: widget.networkService,
    );
    _wifiLanVm = WifiLanViewModel(
      networkService: widget.networkService,
      lanScannerService: widget.lanScannerService ??
          LanScannerService(networkService: widget.networkService),
    );

    unawaited(_settingsVm.load().then((_) async {
      await _analyticsVm.load();
      if (widget.checkUpdateOnLaunch) {
        await _settingsVm.checkForUpdate(silentIfUpToDate: true);
      }
    }));
  }

  @override
  void dispose() {
    _speedTestVm.dispose();
    _diagnosticsVm.dispose();
    _wifiLanVm.dispose();
    _analyticsVm.dispose();
    _settingsVm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsVm,
      builder: (context, _) {
        final s = _settingsVm.settings;
        final themeMode =
            s.themeMode == 'light' ? ThemeMode.light : ThemeMode.dark;

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (ctx) => AppLocalizations.of(ctx)!.appTitle,
          locale: Locale(s.localeCode),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          theme: NetPulseColors.lightTheme(),
          darkTheme: NetPulseColors.darkTheme(),
          themeMode: themeMode,
          home: Builder(
            builder: (ctx) {
              final l10n = AppLocalizations.of(ctx)!;
              final destinations = [
                (
                  label: l10n.navSpeed,
                  icon: Icons.speed_rounded,
                ),
                (
                  label: l10n.navDiagnostics,
                  icon: Icons.monitor_heart_rounded,
                ),
                (
                  label: l10n.navRouter,
                  icon: Icons.router_rounded,
                ),
                (
                  label: l10n.navAnalytics,
                  icon: Icons.analytics_rounded,
                ),
                (
                  label: l10n.navSchedule,
                  icon: Icons.tune_rounded,
                ),
              ];

              final pages = [
                SpeedTestView(viewModel: _speedTestVm),
                DiagnosticsView(viewModel: _diagnosticsVm),
                WifiLanView(viewModel: _wifiLanVm),
                AnalyticsView(viewModel: _analyticsVm),
                SettingsView(
                  viewModel: _settingsVm,
                  onClearHistory: _analyticsVm.clearAll,
                ),
              ];

              return LayoutBuilder(
                builder: (context, constraints) {
                  final useRail = constraints.maxWidth >= 720;
                  final cyan = NetPulseColors.cyanFor(context);
                  return Scaffold(
                    appBar: AppBar(
                      title: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: cyan.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              Icons.speed_rounded,
                              size: 18,
                              color: cyan,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.appTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                  ),
                                ),
                                Text(
                                  l10n.appFamilyTag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: cyan,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    body: useRail
                        ? Row(
                            children: [
                              NavigationRail(
                                selectedIndex: _currentIndex,
                                onDestinationSelected: (i) =>
                                    setState(() => _currentIndex = i),
                                labelType: NavigationRailLabelType.all,
                                destinations: destinations
                                    .map(
                                      (d) => NavigationRailDestination(
                                        icon: Icon(d.icon),
                                        label: Text(d.label),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const VerticalDivider(width: 1),
                              Expanded(
                                child: IndexedStack(
                                  index: _currentIndex,
                                  children: pages,
                                ),
                              ),
                            ],
                          )
                        : IndexedStack(
                            index: _currentIndex,
                            children: pages,
                          ),
                    bottomNavigationBar: useRail
                        ? null
                        : NavigationBar(
                            selectedIndex: _currentIndex,
                            onDestinationSelected: (i) =>
                                setState(() => _currentIndex = i),
                            destinations: destinations
                                .map(
                                  (d) => NavigationDestination(
                                    icon: Icon(d.icon),
                                    label: d.label,
                                  ),
                                )
                                .toList(),
                          ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
