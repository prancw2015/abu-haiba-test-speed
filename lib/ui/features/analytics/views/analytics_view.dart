import 'dart:math' as math;

import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';
import 'package:netpulse/domain/models/speed_test_result.dart';
import 'package:netpulse/domain/models/test_mode.dart';
import 'package:netpulse/l10n/app_localizations.dart';
import 'package:netpulse/ui/core/theme.dart';
import 'package:netpulse/ui/core/widgets/report_card_sheet.dart';
import 'package:netpulse/ui/features/analytics/view_models/analytics_view_model.dart';

class AnalyticsView extends StatelessWidget {
  const AnalyticsView({super.key, required this.viewModel});

  final AnalyticsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cyan = NetPulseColors.cyanFor(context);
    final emerald = NetPulseColors.emeraldFor(context);
    final amber = NetPulseColors.amberFor(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.loading && viewModel.allResults.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (viewModel.allResults.isEmpty && viewModel.communityIspStats.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 56,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.noHistoryYet,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          );
        }

        final maxBucketMbps = viewModel.timeStats.fold<double>(
          1.0,
          (m, e) => math.max(m, e.avgDownloadMbps),
        );
        final peakDelta = viewModel.peakVsMorningDelta;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: RefreshIndicator(
              onRefresh: viewModel.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  // 1. Time-of-Day Comparison Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.schedule_rounded, color: cyan),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.timeOfDayTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          if (peakDelta != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: (peakDelta < -15 ? amber : emerald)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isArabic
                                    ? (peakDelta < 0
                                        ? 'سرعة وقت الذروة بالليل أقل بنسبة ${peakDelta.abs().toStringAsFixed(0)}% مقارنة بالصباح.'
                                        : 'سرعة وقت الذروة أعلى بنسبة ${peakDelta.toStringAsFixed(0)}% مقارنة بالصباح.')
                                    : (peakDelta < 0
                                        ? 'Peak evening download is ${peakDelta.abs().toStringAsFixed(0)}% slower than morning.'
                                        : 'Peak evening download is ${peakDelta.toStringAsFixed(0)}% faster than morning.'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          ...viewModel.timeStats.map(
                            (b) => _TimeBucketBar(
                              label: _bucketLabel(l10n, b.bucket),
                              stats: b,
                              maxMbps: maxBucketMbps,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. ISP & Network Comparison Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.cell_tower_rounded, color: emerald),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.ispComparisonTitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...viewModel.localIspStats.map(
                            (isp) => _IspRow(
                              isp: isp,
                              isArabic: isArabic,
                            ),
                          ),
                          if (viewModel.communityIspStats.isNotEmpty) ...[
                            const Divider(height: 24),
                            Text(
                              isArabic
                                  ? 'إحصائيات المجتمع السحابية (مجهولة الهوية)'
                                  : 'Cloud Community ISP Benchmarks',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: cyan,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            ...viewModel.communityIspStats.map(
                              (isp) => _IspRow(
                                isp: isp,
                                isArabic: isArabic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. History List
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Text(
                        l10n.historyListTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text(isArabic ? 'الكل' : 'All'),
                            selected: viewModel.filter == HistoryFilter.all,
                            onSelected: (_) =>
                                viewModel.setFilter(HistoryFilter.all),
                          ),
                          ChoiceChip(
                            label: Text(isArabic ? 'مجدول' : 'Scheduled'),
                            selected:
                                viewModel.filter == HistoryFilter.scheduled,
                            onSelected: (_) =>
                                viewModel.setFilter(HistoryFilter.scheduled),
                          ),
                          ChoiceChip(
                            label: Text(l10n.modeEco),
                            selected: viewModel.filter == HistoryFilter.eco,
                            onSelected: (_) =>
                                viewModel.setFilter(HistoryFilter.eco),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...viewModel.filteredResults.map(
                    (r) => _HistoryCard(
                      result: r,
                      isArabic: isArabic,
                      onTap: () => _openReport(context, r, isArabic),
                      onDelete: () => viewModel.deleteResult(r.id),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openReport(
    BuildContext context,
    SpeedTestResult r,
    bool isArabic,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportCardSheet(result: r, isArabic: isArabic),
    );
  }

  String _bucketLabel(AppLocalizations l10n, TimeBucket b) {
    return switch (b) {
      TimeBucket.morning => l10n.morningBucket,
      TimeBucket.afternoon => l10n.afternoonBucket,
      TimeBucket.peakEvening => l10n.peakBucket,
      TimeBucket.lateNight => l10n.nightBucket,
    };
  }
}

class _TimeBucketBar extends StatelessWidget {
  const _TimeBucketBar({
    required this.label,
    required this.stats,
    required this.maxMbps,
  });

  final String label;
  final TimeBucketAggregateStats stats;
  final double maxMbps;

  @override
  Widget build(BuildContext context) {
    final frac = stats.testCount > 0
        ? (stats.avgDownloadMbps / maxMbps).clamp(0.0, 1.0)
        : 0.0;
    final barColor = stats.bucket == TimeBucket.peakEvening
        ? NetPulseColors.amberFor(context)
        : NetPulseColors.cyanFor(context);

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    stats.testCount > 0
                        ? '↓ ${stats.avgDownloadMbps.toStringAsFixed(1)} • ↑ ${stats.avgUploadMbps.toStringAsFixed(1)} Mbps • ${stats.avgPingMs.round()} ms (${stats.testCount})'
                        : '--',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: frac,
                  minHeight: 7,
                  color: barColor,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.08),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IspRow extends StatelessWidget {
  const _IspRow({required this.isp, required this.isArabic});
  final IspAggregateStats isp;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final cyan = NetPulseColors.cyanFor(context);
    final emerald = NetPulseColors.emeraldFor(context);

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: isp.isCommunityData
            ? cyan.withValues(alpha: 0.16)
            : emerald.withValues(alpha: 0.16),
        child: Icon(
          isp.isCommunityData ? Icons.public_rounded : Icons.wifi_rounded,
          size: 18,
          color: isp.isCommunityData ? cyan : emerald,
        ),
      ),
      title: Text(
        isp.ispName,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${isArabic ? "الاختبارات" : "Tests"}: ${isp.testCount} • '
        '\u2066Ping ${isp.avgPingMs.round()} ms • +${isp.avgBufferbloatDeltaMs.round()} ms\u2069',
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '↓ ${isp.avgDownloadMbps.toStringAsFixed(1)} Mbps',
              style: TextStyle(
                color: cyan,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            Text(
              '↑ ${isp.avgUploadMbps.toStringAsFixed(1)} Mbps',
              style: TextStyle(
                color: emerald,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.result,
    required this.isArabic,
    required this.onTap,
    required this.onDelete,
  });

  final SpeedTestResult result;
  final bool isArabic;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ts = DateFormat('MM/dd HH:mm').format(result.timestamp);
    final cyan = NetPulseColors.cyanFor(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${result.telemetry.displayNetworkLabel} • \u2066$ts\u2069',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            if (result.isScheduled)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  semanticLabel:
                      isArabic ? 'اختبار مجدول تلقائياً' : 'Scheduled test',
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            Semantics(
              label: isArabic
                  ? 'تقييم Bufferbloat ${result.bufferbloat.grade.label}'
                  : 'Bufferbloat grade ${result.bufferbloat.grade.label}',
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: cyan.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  result.bufferbloat.grade.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: cyan,
                  ),
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '↓ ${result.downloadMbps.toStringAsFixed(1)} Mbps  •  '
              '↑ ${result.uploadMbps.toStringAsFixed(1)} Mbps  •  '
              'Ping ${result.idlePingMs.round()} ms  •  '
              '${result.totalMegabytesUsed.toStringAsFixed(1)} MB',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        trailing: IconButton(
          tooltip: isArabic
              ? 'حذف اختبار $ts'
              : 'Delete test from $ts',
          icon: const Icon(Icons.delete_outline_rounded, size: 20),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
