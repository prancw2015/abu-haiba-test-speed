# ABU HAIBA TEST SPEED (`com.abuhaiba.testspeed`)

تطبيق قياس وتشخيص سرعة الإنترنت المتكامل (Android / iOS) بدون إعلانات، ضمن عائلة تطبيقات **Abu Haiba**.

## أبرز المزايا
- **محرك قياس حقيقي متعدد المسارات:** يقيس البينج الأساسي (مع استبعاد اتصال التهيئة)، والـ Jitter، وفقدان الحزم، والتحميل والرفع عبر تيارات متوازية غير مضغوطة، وكشف هبوط السرعة بعد البداية (Burst Throttling).
- **وضع توفير الباقة (Eco Saver Mode):** يحد استهلاك الاختبار (5 – 25 MB) مع عداد استهلاك فوري بالميجابايت لحماية الباقات المحدودة.
- **كشف الـ Bufferbloat (من A+ إلى F):** يقيس البينج *أثناء* التحميل والرفع مقارنة بوقت السكون لتشخيص سبب اللاج وقت ضغط الشبكة.
- **تقييم التجربة الحقيقية:** ترجمة الأرقام إلى جاهزية الألعاب الأونلاين، مكالمات الفيديو، وعدد بثوث `4K` / `1080p` المتزامنة.
- **المُشخِّص الذكي للشبكة:** يحلل قوة إشارة الـ Wi-Fi (`dBm`)، النطاق (`2.4 / 5 / 6 GHz`)، الـ Bufferbloat، وفقدان الحزم ليقترح السبب والحل العملي.
- **قراءة الـ Wi-Fi وفاحص الراوتر (LAN Scanner):** مراقبة قوة الإشارة لحظياً بالـ `dBm`، التردد، القناة، سرعة الربط، والـ DNS، واكتشاف الأجهزة المتصلة على نفس الراوتر.
- **مراقب استقرار الخط (60 ثانية) وفحص DNS وسيرفرات الألعاب:** قياس P50 / P95 / P99 والتقطيع اللحظي (Micro-drops)، ومقارنة أسرع DNS وسيرفرات الشرق الأوسط وأوروبا.
- **بطاقة تقرير للدعم الفني:** تصدير صورة `PNG` أو ملخص نصي كامل لمشاركته مع مزود الخدمة.
- **الجدولة التلقائية بالخلفية + التحليلات:** اختبارات مجدولة مع خيار Wi-Fi فقط وساعات الهدوء، ومقارنة أوقات اليوم ومزودي الخدمة محلياً وعبر خادم Cloud Run.
- **التحديث الداخلي المباشر من GitHub Releases + Firebase Analytics & Crashlytics:** فحص تلقائي كل 12 ساعة، تنزيل مستأنف، تحقق SHA-256، وتثبيت مباشر داخل التطبيق.

## البنية والتنظيم
- `lib/` — تطبيق Flutter بمعمارية MVVM كاملة ودعم العربية (RTL) والإنجليزية (LTR)
- `android/app/src/main/kotlin/com/abuhaiba/testspeed/` — القنوات الأصلية لقراءة الـ Wi-Fi، جدول ARP، التحديث الداخلي (`AppUpdater`)، وFirebase Analytics/Crashlytics
- `backend/` — خادم قياس السرعة وإحصائيات مزودي الخدمة المجهولة (`Node.js` + Firestore / Cloud Run)
- `.github/workflows/` — بناء تلقائي (`build.yml`) وإصدارات تلقائية (`android-release.yml`) مع تحديث `version.json` في فرع `releases`

## البناء المحلي
```bash
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --release
```

## الخادم السحابي والإحصائيات
- **Google Cloud Run Backend:** `https://abu-haiba-speed-backend-jar5aeenfa-ey.a.run.app`
- **قاعدة البيانات:** Cloud Firestore (`abuhaiba-speed-db`) محمية عبر [`firestore.rules`](firestore.rules) (وصول خادمي فقط؛ التطبيق يقرأ ويكتب عبر `/api/isp-stats`).
- **Firebase Analytics & Crashlytics:** يعمل تلقائياً عند توفر `android/app/google-services.json` محلياً أو سر `GOOGLE_SERVICES_JSON_BASE64` في GitHub Actions.

