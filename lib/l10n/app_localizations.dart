import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Abu Haiba Test Speed'**
  String get appTitle;

  /// No description provided for @appFamilyTag.
  ///
  /// In en, this message translates to:
  /// **'Abu Haiba Apps Family'**
  String get appFamilyTag;

  /// No description provided for @navSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get navSpeed;

  /// No description provided for @navDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get navDiagnostics;

  /// No description provided for @navRouter.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi & LAN'**
  String get navRouter;

  /// No description provided for @navAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get navAnalytics;

  /// No description provided for @navSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get navSchedule;

  /// No description provided for @modeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get modeStandard;

  /// No description provided for @modeEco.
  ///
  /// In en, this message translates to:
  /// **'Eco Saver'**
  String get modeEco;

  /// No description provided for @modeGaming.
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get modeGaming;

  /// No description provided for @startTest.
  ///
  /// In en, this message translates to:
  /// **'Start Speed Test'**
  String get startTest;

  /// No description provided for @stopTest.
  ///
  /// In en, this message translates to:
  /// **'Stop Test'**
  String get stopTest;

  /// No description provided for @testingPhaseIdlePing.
  ///
  /// In en, this message translates to:
  /// **'Measuring baseline latency...'**
  String get testingPhaseIdlePing;

  /// No description provided for @testingPhaseDownload.
  ///
  /// In en, this message translates to:
  /// **'Measuring download throughput...'**
  String get testingPhaseDownload;

  /// No description provided for @testingPhaseUpload.
  ///
  /// In en, this message translates to:
  /// **'Measuring upload throughput...'**
  String get testingPhaseUpload;

  /// No description provided for @testingPhaseBufferbloat.
  ///
  /// In en, this message translates to:
  /// **'Analyzing bufferbloat & diagnosis...'**
  String get testingPhaseBufferbloat;

  /// No description provided for @downloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadLabel;

  /// No description provided for @uploadLabel.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get uploadLabel;

  /// No description provided for @pingLabel.
  ///
  /// In en, this message translates to:
  /// **'Ping'**
  String get pingLabel;

  /// No description provided for @jitterLabel.
  ///
  /// In en, this message translates to:
  /// **'Jitter'**
  String get jitterLabel;

  /// No description provided for @lossLabel.
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get lossLabel;

  /// No description provided for @loadedPingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loaded Ping'**
  String get loadedPingLabel;

  /// No description provided for @dataUsedLabel.
  ///
  /// In en, this message translates to:
  /// **'Data Used'**
  String get dataUsedLabel;

  /// No description provided for @ecoCapBanner.
  ///
  /// In en, this message translates to:
  /// **'Eco Cap: {capMb} MB max'**
  String ecoCapBanner(int capMb);

  /// No description provided for @bufferbloatTitle.
  ///
  /// In en, this message translates to:
  /// **'Bufferbloat Grade'**
  String get bufferbloatTitle;

  /// No description provided for @bufferbloatIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get bufferbloatIdle;

  /// No description provided for @bufferbloatDownloadLoad.
  ///
  /// In en, this message translates to:
  /// **'During Download'**
  String get bufferbloatDownloadLoad;

  /// No description provided for @bufferbloatUploadLoad.
  ///
  /// In en, this message translates to:
  /// **'During Upload'**
  String get bufferbloatUploadLoad;

  /// No description provided for @experienceTitle.
  ///
  /// In en, this message translates to:
  /// **'Real-World Experience'**
  String get experienceTitle;

  /// No description provided for @gamingLabel.
  ///
  /// In en, this message translates to:
  /// **'Online Gaming'**
  String get gamingLabel;

  /// No description provided for @videoCallsLabel.
  ///
  /// In en, this message translates to:
  /// **'Video Calls'**
  String get videoCallsLabel;

  /// No description provided for @streamingLabel.
  ///
  /// In en, this message translates to:
  /// **'4K / HD Streaming'**
  String get streamingLabel;

  /// No description provided for @streamsSupported.
  ///
  /// In en, this message translates to:
  /// **'Up to {count4k}x 4K or {countHd}x 1080p streams'**
  String streamsSupported(int count4k, int countHd);

  /// No description provided for @ratingExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get ratingExcellent;

  /// No description provided for @ratingGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get ratingGood;

  /// No description provided for @ratingFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get ratingFair;

  /// No description provided for @ratingPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get ratingPoor;

  /// No description provided for @doctorTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Network Doctor'**
  String get doctorTitle;

  /// No description provided for @shareReportBtn.
  ///
  /// In en, this message translates to:
  /// **'Share ISP Support Report'**
  String get shareReportBtn;

  /// No description provided for @stabilityMonitorTitle.
  ///
  /// In en, this message translates to:
  /// **'60s Line Stability & Micro-Drops Monitor'**
  String get stabilityMonitorTitle;

  /// No description provided for @startMonitor.
  ///
  /// In en, this message translates to:
  /// **'Start 60s Monitor'**
  String get startMonitor;

  /// No description provided for @stopMonitor.
  ///
  /// In en, this message translates to:
  /// **'Stop Monitor'**
  String get stopMonitor;

  /// No description provided for @dnsBenchmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'DNS Speed Benchmark'**
  String get dnsBenchmarkTitle;

  /// No description provided for @runDnsBenchmark.
  ///
  /// In en, this message translates to:
  /// **'Benchmark DNS'**
  String get runDnsBenchmark;

  /// No description provided for @gamePingTitle.
  ///
  /// In en, this message translates to:
  /// **'Gaming & Cloud Server Latency'**
  String get gamePingTitle;

  /// No description provided for @runGamePing.
  ///
  /// In en, this message translates to:
  /// **'Test Servers'**
  String get runGamePing;

  /// No description provided for @wifiAnalyzerTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Wi-Fi Telemetry'**
  String get wifiAnalyzerTitle;

  /// No description provided for @grantWifiPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Wi-Fi / Location Permission'**
  String get grantWifiPermission;

  /// No description provided for @lanScannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Router & Connected Devices'**
  String get lanScannerTitle;

  /// No description provided for @scanLanBtn.
  ///
  /// In en, this message translates to:
  /// **'Scan Connected Devices'**
  String get scanLanBtn;

  /// No description provided for @scanningLan.
  ///
  /// In en, this message translates to:
  /// **'Scanning subnet...'**
  String get scanningLan;

  /// No description provided for @analyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'History & Insights'**
  String get analyticsTitle;

  /// No description provided for @timeOfDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Time-of-Day Performance'**
  String get timeOfDayTitle;

  /// No description provided for @ispComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'ISP & Network Comparison'**
  String get ispComparisonTitle;

  /// No description provided for @morningBucket.
  ///
  /// In en, this message translates to:
  /// **'Morning (6AM–12PM)'**
  String get morningBucket;

  /// No description provided for @afternoonBucket.
  ///
  /// In en, this message translates to:
  /// **'Afternoon (12PM–6PM)'**
  String get afternoonBucket;

  /// No description provided for @peakBucket.
  ///
  /// In en, this message translates to:
  /// **'Peak Evening (6PM–12AM)'**
  String get peakBucket;

  /// No description provided for @nightBucket.
  ///
  /// In en, this message translates to:
  /// **'Late Night (12AM–6AM)'**
  String get nightBucket;

  /// No description provided for @historyListTitle.
  ///
  /// In en, this message translates to:
  /// **'Test History'**
  String get historyListTitle;

  /// No description provided for @noHistoryYet.
  ///
  /// In en, this message translates to:
  /// **'No speed tests recorded yet. Run your first test to unlock analytics.'**
  String get noHistoryYet;

  /// No description provided for @schedulerTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic Test Scheduler'**
  String get schedulerTitle;

  /// No description provided for @enableSchedule.
  ///
  /// In en, this message translates to:
  /// **'Enable Scheduled Tests'**
  String get enableSchedule;

  /// No description provided for @intervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Test Interval'**
  String get intervalLabel;

  /// No description provided for @wifiOnlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Only (Protect Cellular Quota)'**
  String get wifiOnlyLabel;

  /// No description provided for @ecoOnlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Use Eco Mode for Scheduled Runs'**
  String get ecoOnlyLabel;

  /// No description provided for @quietHoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Quiet Hours (1 AM – 7 AM)'**
  String get quietHoursLabel;

  /// No description provided for @runScheduledNow.
  ///
  /// In en, this message translates to:
  /// **'Run Scheduled Check Now'**
  String get runScheduledNow;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get settingsTitle;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// No description provided for @ecoCapSetting.
  ///
  /// In en, this message translates to:
  /// **'Eco Mode Data Limit'**
  String get ecoCapSetting;

  /// No description provided for @serverNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Speed Test Server'**
  String get serverNodeLabel;

  /// No description provided for @customServerUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom Speed Server URL'**
  String get customServerUrlLabel;

  /// No description provided for @cloudSyncLabel.
  ///
  /// In en, this message translates to:
  /// **'Cloud Community ISP Sync'**
  String get cloudSyncLabel;

  /// No description provided for @cloudBackendUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backend URL'**
  String get cloudBackendUrlLabel;

  /// No description provided for @clearHistoryBtn.
  ///
  /// In en, this message translates to:
  /// **'Clear All History'**
  String get clearHistoryBtn;

  /// No description provided for @appUpdateCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Online App Update'**
  String get appUpdateCardTitle;

  /// No description provided for @currentVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Version: {version}'**
  String currentVersionLabel(String version);

  /// No description provided for @updateIdleHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-checks every 12h via GitHub Releases'**
  String get updateIdleHint;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for a new update...'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You are on the latest version'**
  String get updateUpToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available now!'**
  String updateAvailable(String version);

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Version {version} verified — ready to install'**
  String updateReady(String version);

  /// No description provided for @checkUpdatesBtn.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get checkUpdatesBtn;

  /// No description provided for @checkingBtn.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get checkingBtn;

  /// No description provided for @updateNowBtn.
  ///
  /// In en, this message translates to:
  /// **'Update Now ({version})'**
  String updateNowBtn(String version);

  /// No description provided for @installNowBtn.
  ///
  /// In en, this message translates to:
  /// **'Install Now ({version})'**
  String installNowBtn(String version);

  /// No description provided for @cancelUpdateBtn.
  ///
  /// In en, this message translates to:
  /// **'Cancel Update Download'**
  String get cancelUpdateBtn;

  /// No description provided for @updateAutoFooter.
  ///
  /// In en, this message translates to:
  /// **'Automatic update notifications enabled every 12 hours'**
  String get updateAutoFooter;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
