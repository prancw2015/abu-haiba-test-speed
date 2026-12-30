// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Abu Haiba Test Speed';

  @override
  String get appFamilyTag => 'Abu Haiba Apps Family';

  @override
  String get navSpeed => 'Speed';

  @override
  String get navDiagnostics => 'Diagnostics';

  @override
  String get navRouter => 'Wi-Fi & LAN';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navSchedule => 'Schedule';

  @override
  String get modeStandard => 'Standard';

  @override
  String get modeEco => 'Eco Saver';

  @override
  String get modeGaming => 'Gaming';

  @override
  String get startTest => 'Start Speed Test';

  @override
  String get stopTest => 'Stop Test';

  @override
  String get testingPhaseIdlePing => 'Measuring baseline latency...';

  @override
  String get testingPhaseDownload => 'Measuring download throughput...';

  @override
  String get testingPhaseUpload => 'Measuring upload throughput...';

  @override
  String get testingPhaseBufferbloat => 'Analyzing bufferbloat & diagnosis...';

  @override
  String get downloadLabel => 'Download';

  @override
  String get uploadLabel => 'Upload';

  @override
  String get pingLabel => 'Ping';

  @override
  String get jitterLabel => 'Jitter';

  @override
  String get lossLabel => 'Loss';

  @override
  String get loadedPingLabel => 'Loaded Ping';

  @override
  String get dataUsedLabel => 'Data Used';

  @override
  String ecoCapBanner(int capMb) {
    return 'Eco Cap: $capMb MB max';
  }

  @override
  String get bufferbloatTitle => 'Bufferbloat Grade';

  @override
  String get bufferbloatIdle => 'Idle';

  @override
  String get bufferbloatDownloadLoad => 'During Download';

  @override
  String get bufferbloatUploadLoad => 'During Upload';

  @override
  String get experienceTitle => 'Real-World Experience';

  @override
  String get gamingLabel => 'Online Gaming';

  @override
  String get videoCallsLabel => 'Video Calls';

  @override
  String get streamingLabel => '4K / HD Streaming';

  @override
  String streamsSupported(int count4k, int countHd) {
    return 'Up to ${count4k}x 4K or ${countHd}x 1080p streams';
  }

  @override
  String get ratingExcellent => 'Excellent';

  @override
  String get ratingGood => 'Good';

  @override
  String get ratingFair => 'Fair';

  @override
  String get ratingPoor => 'Poor';

  @override
  String get doctorTitle => 'Smart Network Doctor';

  @override
  String get shareReportBtn => 'Share ISP Support Report';

  @override
  String get stabilityMonitorTitle =>
      '60s Line Stability & Micro-Drops Monitor';

  @override
  String get startMonitor => 'Start 60s Monitor';

  @override
  String get stopMonitor => 'Stop Monitor';

  @override
  String get dnsBenchmarkTitle => 'DNS Speed Benchmark';

  @override
  String get runDnsBenchmark => 'Benchmark DNS';

  @override
  String get gamePingTitle => 'Gaming & Cloud Server Latency';

  @override
  String get runGamePing => 'Test Servers';

  @override
  String get wifiAnalyzerTitle => 'Live Wi-Fi Telemetry';

  @override
  String get grantWifiPermission => 'Grant Wi-Fi / Location Permission';

  @override
  String get lanScannerTitle => 'Router & Connected Devices';

  @override
  String get scanLanBtn => 'Scan Connected Devices';

  @override
  String get scanningLan => 'Scanning subnet...';

  @override
  String get analyticsTitle => 'History & Insights';

  @override
  String get timeOfDayTitle => 'Time-of-Day Performance';

  @override
  String get ispComparisonTitle => 'ISP & Network Comparison';

  @override
  String get morningBucket => 'Morning (6AM–12PM)';

  @override
  String get afternoonBucket => 'Afternoon (12PM–6PM)';

  @override
  String get peakBucket => 'Peak Evening (6PM–12AM)';

  @override
  String get nightBucket => 'Late Night (12AM–6AM)';

  @override
  String get historyListTitle => 'Test History';

  @override
  String get noHistoryYet =>
      'No speed tests recorded yet. Run your first test to unlock analytics.';

  @override
  String get schedulerTitle => 'Automatic Test Scheduler';

  @override
  String get enableSchedule => 'Enable Scheduled Tests';

  @override
  String get intervalLabel => 'Test Interval';

  @override
  String get wifiOnlyLabel => 'Wi-Fi Only (Protect Cellular Quota)';

  @override
  String get ecoOnlyLabel => 'Use Eco Mode for Scheduled Runs';

  @override
  String get quietHoursLabel => 'Quiet Hours (1 AM – 7 AM)';

  @override
  String get runScheduledNow => 'Run Scheduled Check Now';

  @override
  String get settingsTitle => 'App Settings';

  @override
  String get languageLabel => 'Language';

  @override
  String get themeLabel => 'Theme';

  @override
  String get ecoCapSetting => 'Eco Mode Data Limit';

  @override
  String get serverNodeLabel => 'Speed Test Server';

  @override
  String get customServerUrlLabel => 'Custom Speed Server URL';

  @override
  String get cloudSyncLabel => 'Cloud Community ISP Sync';

  @override
  String get cloudBackendUrlLabel => 'Cloud Backend URL';

  @override
  String get clearHistoryBtn => 'Clear All History';

  @override
  String get appUpdateCardTitle => 'Online App Update';

  @override
  String currentVersionLabel(String version) {
    return 'Current Version: $version';
  }

  @override
  String get updateIdleHint => 'Auto-checks every 12h via GitHub Releases';

  @override
  String get updateChecking => 'Checking for a new update...';

  @override
  String get updateUpToDate => 'You are on the latest version';

  @override
  String updateAvailable(String version) {
    return 'Version $version is available now!';
  }

  @override
  String updateReady(String version) {
    return 'Version $version verified — ready to install';
  }

  @override
  String get checkUpdatesBtn => 'Check for Updates';

  @override
  String get checkingBtn => 'Checking...';

  @override
  String updateNowBtn(String version) {
    return 'Update Now ($version)';
  }

  @override
  String installNowBtn(String version) {
    return 'Install Now ($version)';
  }

  @override
  String get cancelUpdateBtn => 'Cancel Update Download';

  @override
  String get updateAutoFooter =>
      'Automatic update notifications enabled every 12 hours';
}
