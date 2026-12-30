import '../models/bufferbloat_report.dart';
import '../models/network_diagnosis.dart';
import '../models/test_mode.dart';
import '../models/wifi_telemetry.dart';

class SmartNetworkDoctor {
  const SmartNetworkDoctor();

  NetworkDiagnosis diagnose({
    required double downloadMbps,
    required double uploadMbps,
    required double idlePingMs,
    required double jitterMs,
    required double packetLossPercent,
    required bool burstThrottlingDetected,
    required BufferbloatReport bufferbloat,
    required WifiTelemetry telemetry,
  }) {
    final issues = <DiagnosisIssue>[];

    // 1. Weak Wi-Fi RSSI check
    final rssi = telemetry.rssiDbm;
    if (telemetry.isWifi && rssi != null && rssi < -70) {
      final isCritical = rssi < -80;
      issues.add(
        DiagnosisIssue(
          code: 'weak_wifi_signal',
          severity: isCritical
              ? DiagnosisSeverity.critical
              : DiagnosisSeverity.warning,
          titleAr: 'إشارة الواي فاي ضعيفة ($rssi dBm)',
          titleEn: 'Weak Wi-Fi Signal ($rssi dBm)',
          causeAr:
              'قوة إشارة الراوتر الواصلة للجهاز منخفضة بسبب المسافة أو الجدران، مما يرفع الفقد والتذبذب.',
          causeEn:
              'Signal strength reaching your device is low due to distance or walls, increasing latency spikes.',
          fixAr:
              'اقترب من الراوتر، تجنب وضعه داخل دواليب مغلقة، أو استخدم موزع Mesh / كابل LAN للأجهزة الثابتة.',
          fixEn:
              'Move closer to the router, avoid enclosed cabinets, or add a Mesh node / wired Ethernet.',
        ),
      );
    }

    // 2. 2.4 GHz congestion check
    if (telemetry.isWifi &&
        telemetry.band == '2.4 GHz' &&
        (downloadMbps < 45 || jitterMs > 15)) {
      issues.add(
        const DiagnosisIssue(
          code: 'band_24ghz_congestion',
          severity: DiagnosisSeverity.info,
          titleAr: 'الاتصال على تردد 2.4 GHz المزدحم',
          titleEn: 'Connected on Congested 2.4 GHz Band',
          causeAr:
              'نطاق 2.4 GHz يتأثر بتداخل شبكات الجيران والبلوتوث ويحد السرعة القصوى الفعلية.',
          causeEn:
              'The 2.4 GHz band suffers from neighbor Wi-Fi and Bluetooth interference and caps peak throughput.',
          fixAr:
              'لو كنت قريباً من الراوتر، اتصل بشبكة 5 GHz للحصول على سرعة أعلى وزمن استجابة أكثر ثباتاً.',
          fixEn:
              'If near the router, switch to your 5 GHz SSID for faster speeds and lower jitter.',
        ),
      );
    }

    // 3. Bufferbloat detection
    if (bufferbloat.grade == BufferbloatGrade.d ||
        bufferbloat.grade == BufferbloatGrade.f ||
        bufferbloat.grade == BufferbloatGrade.c) {
      final severe = bufferbloat.grade == BufferbloatGrade.d ||
          bufferbloat.grade == BufferbloatGrade.f;
      issues.add(
        DiagnosisIssue(
          code: 'bufferbloat_detected',
          severity:
              severe ? DiagnosisSeverity.critical : DiagnosisSeverity.warning,
          titleAr:
              'ارتفاع البينج تحت الضغط (Bufferbloat ${bufferbloat.grade.label})',
          titleEn:
              'Latency Spikes Under Load (Bufferbloat ${bufferbloat.grade.label})',
          causeAr:
              'يرتفع البينج بمقدار +${bufferbloat.maxDeltaMs.round()} ms أثناء التحميل أو الرفع لأن طابور الراوتر يمتلئ بحزم البيانات الكبيرة.',
          causeEn:
              'Ping increases by +${bufferbloat.maxDeltaMs.round()} ms during traffic load because router queues fill up.',
          fixAr:
              'فعّل ميزة QoS أو SQM (Smart Queue Management) من إعدادات الراوتر، وحدد سرعة الرفع بنسبة 90% من خطك.',
          fixEn:
              'Enable SQM / QoS in your router settings and cap upload shaping at ~90% of line rate.',
        ),
      );
    }

    // 4. Packet loss
    if (packetLossPercent >= 1.0) {
      issues.add(
        DiagnosisIssue(
          code: 'packet_loss',
          severity: packetLossPercent >= 3.0
              ? DiagnosisSeverity.critical
              : DiagnosisSeverity.warning,
          titleAr:
              'فقدان حزم بيانات (${packetLossPercent.toStringAsFixed(1)}%)',
          titleEn:
              'Packet Loss Detected (${packetLossPercent.toStringAsFixed(1)}%)',
          causeAr:
              'بعض حزم البيانات لا تصل، وهو ما يسبب تقطيعاً فورياً في الألعاب والمكالمات الصوتية.',
          causeEn:
              'Network packets are dropping in transit, causing rubber-banding in games and audio cutouts.',
          fixAr:
              'افحص جودة سلك التليفون والسبليتر (في خطوط VDSL)، أو أعد تشغيل الراوتر، وتواصل مع مزود الخدمة لفحص الـ SNR/Attenuation.',
          fixEn:
              'Check DSL/fiber patch cables and splitters, reboot the router, or contact your ISP to inspect line SNR.',
        ),
      );
    }

    // 5. High Jitter
    if (jitterMs >= 20) {
      issues.add(
        DiagnosisIssue(
          code: 'high_jitter',
          severity: DiagnosisSeverity.warning,
          titleAr: 'تذبذب مرتفع في البينج (Jitter ${jitterMs.toStringAsFixed(1)} ms)',
          titleEn: 'High Jitter (${jitterMs.toStringAsFixed(1)} ms)',
          causeAr:
              'عدم استقرار زمن الاستجابة يشير غالباً لتداخل لاسلكي أو ضغط لحظي على برج الشبكة أو الكابينة.',
          causeEn:
              'Unstable round-trip times typically indicate wireless interference or ISP node congestion.',
          fixAr:
              'جرّب إيقاف التحميلات الخلفية في الأجهزة الأخرى على الشبكة أو التبديل إلى كابل Ethernet عند اللعب.',
          fixEn:
              'Pause background downloads/backups on other devices or switch to Ethernet for real-time tasks.',
        ),
      );
    }

    // 6. Burst throttling / unstable line
    if (burstThrottlingDetected) {
      issues.add(
        const DiagnosisIssue(
          code: 'burst_throttling',
          severity: DiagnosisSeverity.warning,
          titleAr: 'هبوط السرعة بعد البداية (Burst Throttling)',
          titleEn: 'Speed Drops After Initial Burst',
          causeAr:
              'الخط يبدأ بسرعة مرتفعة في أول ثانيتين ثم ينخفض بشكل ملحوظ، مما يدل على ضغط شبكة أو تقييد سرعة من المزود.',
          causeEn:
              'Throughput starts high in the first 2 seconds then drops sharply, suggesting traffic shaping or congestion.',
          fixAr:
              'قارن النتيجة في أوقات مختلفة من اليوم عبر تبويب التحليلات لمتابعة وقت الذروة.',
          fixEn:
              'Compare tests across different times of day in Analytics to confirm peak-hour congestion.',
        ),
      );
    }

    // 7. Upload bottleneck
    if (uploadMbps < 2.0 && downloadMbps >= 10) {
      issues.add(
        DiagnosisIssue(
          code: 'upload_bottleneck',
          severity: DiagnosisSeverity.warning,
          titleAr:
              'ضعف سرعة الرفع (${uploadMbps.toStringAsFixed(1)} Mbps)',
          titleEn:
              'Upload Bandwidth Bottleneck (${uploadMbps.toStringAsFixed(1)} Mbps)',
          causeAr:
              'سرعة الرفع المنخفضة تؤثر بشدة على اجتماعات الفيديو ورفع الملفات وقد تخنق التحميل نفسه.',
          causeEn:
              'Low upload bandwidth severely degrades video calls, cloud backups, and TCP ACKs.',
          fixAr:
              'تأكد من عدم وجود نسخ احتياطي (Google Photos / iCloud) شغال في الخلفية أثناء المكالمات.',
          fixEn:
              'Pause cloud photo/video backups during video calls or live streams.',
        ),
      );
    }

    // 8. High baseline ping
    if (idlePingMs > 95 && issues.isEmpty) {
      issues.add(
        DiagnosisIssue(
          code: 'high_baseline_ping',
          severity: DiagnosisSeverity.info,
          titleAr:
              'زمن الاستجابة الأساسي مرتفع (${idlePingMs.round()} ms)',
          titleEn: 'Elevated Baseline Ping (${idlePingMs.round()} ms)',
          causeAr:
              'المسار بينك وبين سيرفر الاختبار طويل أو يمر عبر توجيه دولي مزدحم.',
          causeEn:
              'Routing distance to the active test server is relatively high.',
          fixAr:
              'جرب اختبار بينج السيرفرات والـ DNS من تبويب التشخيص لاختيار أقرب نقطة استجابة.',
          fixEn:
              'Run the DNS and regional server benchmark in Diagnostics to pick the fastest endpoint.',
        ),
      );
    }

    if (issues.isEmpty) {
      issues.add(
        const DiagnosisIssue(
          code: 'healthy_connection',
          severity: DiagnosisSeverity.healthy,
          titleAr: 'اتصالك مستقر وممتاز',
          titleEn: 'Connection is Healthy & Stable',
          causeAr:
              'السرعة وزمن الاستجابة والـ Jitter واستجابة الخط تحت الضغط في النطاق المثالي.',
          causeEn:
              'Throughput, latency, jitter, and loaded responsiveness are all within healthy ranges.',
          fixAr:
              'لا توجد إجراءات مطلوبة حالياً. يمكنك جدولة فحص تلقائي لمتابعة الأداء على مدار اليوم.',
          fixEn:
              'No action needed right now. You can enable scheduled checks to track 24-hour consistency.',
        ),
      );
    }

    var worst = DiagnosisSeverity.healthy;
    for (final issue in issues) {
      if (issue.severity.index > worst.index) {
        worst = issue.severity;
      }
    }

    return NetworkDiagnosis(
      overallSeverity: worst,
      issues: issues,
    );
  }
}
