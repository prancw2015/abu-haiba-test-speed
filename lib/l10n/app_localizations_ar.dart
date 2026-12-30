// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'أبوهيبه لقياس السرعة';

  @override
  String get appFamilyTag => 'من عائلة تطبيقات أبوهيبه';

  @override
  String get navSpeed => 'القياس';

  @override
  String get navDiagnostics => 'التشخيص';

  @override
  String get navRouter => 'الراوتر';

  @override
  String get navAnalytics => 'التحليلات';

  @override
  String get navSchedule => 'الجدولة';

  @override
  String get modeStandard => 'قياسي';

  @override
  String get modeEco => 'توفير الباقة';

  @override
  String get modeGaming => 'ألعاب';

  @override
  String get startTest => 'ابدأ قياس السرعة';

  @override
  String get stopTest => 'إيقاف القياس';

  @override
  String get testingPhaseIdlePing => 'قياس زمن الاستجابة الأساسي...';

  @override
  String get testingPhaseDownload => 'قياس سرعة التحميل الحقيقية...';

  @override
  String get testingPhaseUpload => 'قياس سرعة الرفع...';

  @override
  String get testingPhaseBufferbloat => 'تحليل ضغط الراوتر والتشخيص الذكي...';

  @override
  String get downloadLabel => 'التحميل';

  @override
  String get uploadLabel => 'الرفع';

  @override
  String get pingLabel => 'البينج';

  @override
  String get jitterLabel => 'التذبذب';

  @override
  String get lossLabel => 'الفقد';

  @override
  String get loadedPingLabel => 'بينج تحت الضغط';

  @override
  String get dataUsedLabel => 'الاستهلاك';

  @override
  String ecoCapBanner(int capMb) {
    return 'وضع التوفير: بحد أقصى $capMb ميجابايت';
  }

  @override
  String get bufferbloatTitle => 'كشف ضغط الراوتر (Bufferbloat)';

  @override
  String get bufferbloatIdle => 'سكون';

  @override
  String get bufferbloatDownloadLoad => 'أثناء التحميل';

  @override
  String get bufferbloatUploadLoad => 'أثناء الرفع';

  @override
  String get experienceTitle => 'تقييم التجربة الفعلية';

  @override
  String get gamingLabel => 'الألعاب الأونلاين';

  @override
  String get videoCallsLabel => 'مكالمات الفيديو';

  @override
  String get streamingLabel => 'مشاهدة 4K / HD';

  @override
  String streamsSupported(int count4k, int countHd) {
    return 'يدعم حتى $count4k بث 4K أو $countHd بث 1080p معاً';
  }

  @override
  String get ratingExcellent => 'ممتاز';

  @override
  String get ratingGood => 'جيد';

  @override
  String get ratingFair => 'متوسط';

  @override
  String get ratingPoor => 'ضعيف';

  @override
  String get doctorTitle => 'المُشخِّص الذكي للشبكة';

  @override
  String get shareReportBtn => 'مشاركة تقرير الدعم الفني';

  @override
  String get stabilityMonitorTitle => 'مراقب استقرار الخط والتقطيع (60 ثانية)';

  @override
  String get startMonitor => 'بدء المراقبة (60 ث)';

  @override
  String get stopMonitor => 'إيقاف المراقبة';

  @override
  String get dnsBenchmarkTitle => 'فحص أسرع DNS';

  @override
  String get runDnsBenchmark => 'اختبار الـ DNS';

  @override
  String get gamePingTitle => 'بينج سيرفرات الألعاب والسحابة';

  @override
  String get runGamePing => 'فحص السيرفرات';

  @override
  String get wifiAnalyzerTitle => 'قراءات إشارة الواي فاي المباشرة';

  @override
  String get grantWifiPermission => 'تفعيل صلاحية قراءة الواي فاي';

  @override
  String get lanScannerTitle => 'الراوتر والأجهزة المتصلة';

  @override
  String get scanLanBtn => 'فحص الأجهزة المتصلة';

  @override
  String get scanningLan => 'جاري فحص الشبكة المحلية...';

  @override
  String get analyticsTitle => 'السجل والمقارنات';

  @override
  String get timeOfDayTitle => 'مقارنة أداء أوقات اليوم';

  @override
  String get ispComparisonTitle => 'مقارنة مزودي الخدمة والشبكات';

  @override
  String get morningBucket => 'الصباح (6ص – 12م)';

  @override
  String get afternoonBucket => 'الظهر (12م – 6م)';

  @override
  String get peakBucket => 'وقت الذروة (6م – 12ص)';

  @override
  String get nightBucket => 'آخر الليل (12ص – 6ص)';

  @override
  String get historyListTitle => 'سجل الاختبارات السابقة';

  @override
  String get noHistoryYet =>
      'لا توجد اختبارات مسجلة بعد. ابدأ أول قياس لعرض التحليلات والمقارنات.';

  @override
  String get schedulerTitle => 'جدول الاختبارات التلقائي';

  @override
  String get enableSchedule => 'تفعيل الفحص التلقائي بالخلفية';

  @override
  String get intervalLabel => 'تكرار الفحص';

  @override
  String get wifiOnlyLabel => 'عبر Wi-Fi فقط (حماية باقة الموبايل)';

  @override
  String get ecoOnlyLabel => 'استخدام وضع توفير الباقة للفحص التلقائي';

  @override
  String get quietHoursLabel => 'ساعات الهدوء (1 ص – 7 ص)';

  @override
  String get runScheduledNow => 'تنفيذ فحص مجدول الآن';

  @override
  String get settingsTitle => 'إعدادات التطبيق';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get themeLabel => 'المظهر';

  @override
  String get ecoCapSetting => 'حد استهلاك وضع التوفير';

  @override
  String get serverNodeLabel => 'سيرفر القياس';

  @override
  String get customServerUrlLabel => 'رابط سيرفر مخصص';

  @override
  String get cloudSyncLabel => 'مشاركة إحصائيات المزودين المجهولة';

  @override
  String get cloudBackendUrlLabel => 'رابط الخادم السحابي';

  @override
  String get clearHistoryBtn => 'مسح السجل بالكامل';

  @override
  String get appUpdateCardTitle => 'تحديث التطبيق أونلاين';

  @override
  String currentVersionLabel(String version) {
    return 'الإصدار الحالي: $version';
  }

  @override
  String get updateIdleHint => 'فحص تلقائي وإشعارات كل 12 ساعة من GitHub';

  @override
  String get updateChecking => 'جاري التحقق من وجود تحديث جديد...';

  @override
  String get updateUpToDate => 'لديك أحدث إصدار متاح';

  @override
  String updateAvailable(String version) {
    return 'يتوفر الإصدار $version الآن!';
  }

  @override
  String updateReady(String version) {
    return 'تم تنزيل الإصدار $version والتحقق منه — جاهز للتثبيت';
  }

  @override
  String get checkUpdatesBtn => 'التحقق من وجود تحديثات';

  @override
  String get checkingBtn => 'جاري الفحص...';

  @override
  String updateNowBtn(String version) {
    return 'تحديث الآن ($version)';
  }

  @override
  String installNowBtn(String version) {
    return 'تثبيت الآن ($version)';
  }

  @override
  String get cancelUpdateBtn => 'إلغاء تنزيل التحديث';

  @override
  String get updateAutoFooter =>
      'إشعارات التحديثات التلقائية مفعّلة كل 12 ساعة';
}
