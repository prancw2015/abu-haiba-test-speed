import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../domain/models/speed_test_result.dart';
import '../theme.dart';

class ReportCardSheet extends StatefulWidget {
  const ReportCardSheet({
    super.key,
    required this.result,
    required this.isArabic,
  });

  final SpeedTestResult result;
  final bool isArabic;

  @override
  State<ReportCardSheet> createState() => _ReportCardSheetState();
}

class _ReportCardSheetState extends State<ReportCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  String _buildSupportText() {
    final r = widget.result;
    final formattedTime = DateFormat('yyyy-MM-dd HH:mm').format(r.timestamp);
    final isp = r.telemetry.ispName ?? r.telemetry.displayNetworkLabel;
    final rssi = r.telemetry.rssiDbm != null
        ? '${r.telemetry.rssiDbm} dBm (${r.telemetry.band ?? ''})'
        : r.telemetry.connectionType;

    if (widget.isArabic) {
      return '''
تقرير تشخيص الشبكة - Abu Haiba Test Speed
التاريخ: $formattedTime
مزود الخدمة / الشبكة: $isp ($rssi)
الخادم: ${r.serverHost}
التحميل: ${r.downloadMbps.toStringAsFixed(1)} Mbps
الرفع: ${r.uploadMbps.toStringAsFixed(1)} Mbps
البينج الأساسي: ${r.idlePingMs.toStringAsFixed(1)} ms
التذبذب (Jitter): ${r.jitterMs.toStringAsFixed(1)} ms
فقدان الحزم (Packet Loss): ${r.packetLossPercent.toStringAsFixed(1)}%
بينج تحت الضغط: تحميل ${r.downloadLoadedPingMs.toStringAsFixed(0)} ms | رفع ${r.uploadLoadedPingMs.toStringAsFixed(0)} ms (Bufferbloat ${r.bufferbloat.grade.label})
''';
    }

    return '''
Abu Haiba Test Speed - Diagnostic Report
Timestamp: $formattedTime
ISP / Network: $isp ($rssi)
Test Server: ${r.serverHost}
Download: ${r.downloadMbps.toStringAsFixed(1)} Mbps
Upload: ${r.uploadMbps.toStringAsFixed(1)} Mbps
Idle Ping: ${r.idlePingMs.toStringAsFixed(1)} ms
Jitter: ${r.jitterMs.toStringAsFixed(1)} ms
Packet Loss: ${r.packetLossPercent.toStringAsFixed(1)}%
Loaded Latency: DL ${r.downloadLoadedPingMs.toStringAsFixed(0)} ms | UL ${r.uploadLoadedPingMs.toStringAsFixed(0)} ms (Bufferbloat ${r.bufferbloat.grade.label})
''';
  }

  Future<void> _shareAsImage() async {
    setState(() => _sharing = true);
    try {
      final boundary = _cardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final dir = await getTemporaryDirectory();
          final file = File(
            '${dir.path}/abuhaiba_speed_report_${widget.result.id}.png',
          );
          await file.writeAsBytes(byteData.buffer.asUint8List());
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(file.path)],
              text: _buildSupportText(),
              subject: 'Abu Haiba Test Speed - Diagnostic Report',
            ),
          );
          return;
        }
      }
      await SharePlus.instance.share(
        ShareParams(text: _buildSupportText()),
      );
    } catch (_) {
      await SharePlus.instance.share(
        ShareParams(text: _buildSupportText()),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _copyText() async {
    await Clipboard.setData(ClipboardData(text: _buildSupportText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isArabic
              ? 'تم نسخ تقرير الدعم الفني'
              : 'Support report copied to clipboard',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final formattedTime = DateFormat('yyyy-MM-dd • HH:mm').format(r.timestamp);
    final isp = r.telemetry.ispName ?? r.telemetry.displayNetworkLabel;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.isArabic
                        ? 'بطاقة تقرير الدعم الفني'
                        : 'Support Diagnostic Card',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  IconButton(
                    tooltip: widget.isArabic ? 'إغلاق' : 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              RepaintBoundary(
                key: _cardKey,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0D1526), Color(0xFF090E1A)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: NetPulseColors.cyan.withValues(alpha: 0.4),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: NetPulseColors.cyan
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.speed_rounded,
                                  color: NetPulseColors.cyan,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Abu Haiba Test Speed',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      widget.isArabic
                                          ? 'من عائلة تطبيقات أبوهيبه • قياس موثّق'
                                          : 'Abu Haiba Apps • Verified Telemetry',
                                      style: const TextStyle(
                                        color: Color(0xFFCBD5E1),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: NetPulseColors.emerald
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${widget.isArabic ? "تقييم الضغط" : "Bufferbloat"} ${r.bufferbloat.grade.label}',
                              style: const TextStyle(
                                color: NetPulseColors.emerald,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '$isp • $formattedTime',
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricBlock(
                              label:
                                  widget.isArabic ? 'التحميل' : 'DOWNLOAD',
                              value: r.downloadMbps.toStringAsFixed(1),
                              unit: 'Mbps',
                              color: NetPulseColors.cyan,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricBlock(
                              label: widget.isArabic ? 'الرفع' : 'UPLOAD',
                              value: r.uploadMbps.toStringAsFixed(1),
                              unit: 'Mbps',
                              color: NetPulseColors.emerald,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniChip(
                              label: widget.isArabic ? 'البينج' : 'Ping',
                              value: '${r.idlePingMs.toStringAsFixed(0)} ms',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniChip(
                              label: widget.isArabic ? 'التذبذب' : 'Jitter',
                              value: '${r.jitterMs.toStringAsFixed(1)} ms',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MiniChip(
                              label: widget.isArabic ? 'الفقد' : 'Loss',
                              value:
                                  '${r.packetLossPercent.toStringAsFixed(1)}%',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${widget.isArabic ? "ضغط الشبكة" : "Loaded Ping"}: '
                        'DL ${r.downloadLoadedPingMs.round()} ms • '
                        'UL ${r.uploadLoadedPingMs.round()} ms • '
                        '${widget.isArabic ? "الاستهلاك" : "Used"}: ${r.totalMegabytesUsed.toStringAsFixed(1)} MB',
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 11,
                        ),
                      ),
                      if (r.telemetry.rssiDbm != null) ...[
                        const SizedBox(height: 4),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            'Wi-Fi: ${r.telemetry.rssiDbm} dBm • ${r.telemetry.band ?? ""} • ${r.serverHost}',
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: OutlinedButton.icon(
                        onPressed: _copyText,
                        icon: const Icon(Icons.copy_rounded),
                        label: Text(widget.isArabic ? 'نسخ النص' : 'Copy Text'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FilledButton.icon(
                        onPressed: _sharing ? null : _shareAsImage,
                        icon: _sharing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.share_rounded),
                        label: Text(
                          widget.isArabic ? 'مشاركة كصورة' : 'Share Card PNG',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricBlock extends StatelessWidget {
  const _MetricBlock({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF131E33),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: color,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      unit,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF131E33),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
            ),
            const SizedBox(height: 2),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
