import 'package:material_ui/material_ui.dart';
import 'package:netpulse/l10n/app_localizations.dart';
import 'package:netpulse/ui/core/theme.dart';
import 'package:netpulse/ui/core/widgets/speed_gauge_painter.dart';
import 'package:netpulse/ui/features/diagnostics/view_models/diagnostics_view_model.dart';

class DiagnosticsView extends StatelessWidget {
  const DiagnosticsView({super.key, required this.viewModel});

  final DiagnosticsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final report = viewModel.stabilityReport;
        final values = report?.samples
                .map((s) => s.latencyMs ?? 200.0)
                .toList() ??
            const <double>[];
        final spikeIndices = <int>{};
        if (report != null) {
          for (var i = 0; i < report.samples.length; i++) {
            if (report.samples[i].isSpike || report.samples[i].timedOut) {
              spikeIndices.add(i);
            }
          }
        }

        final cyan = NetPulseColors.cyanFor(context);
        final emerald = NetPulseColors.emeraldFor(context);
        final amber = NetPulseColors.amberFor(context);
        final coral = NetPulseColors.coralFor(context);

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. 60s Stability & Micro-Drops Monitor
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.monitor_heart_rounded, color: cyan),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.stabilityMonitorTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isArabic
                              ? 'يرسل نبضات مستمرة كل 500ms لاكتشاف التقطيع اللحظي (Micro-drops) وتذبذب الخط.'
                              : 'Sends continuous probes every 500ms to detect micro-drops, spikes, and packet loss.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.74),
                              ),
                        ),
                        const SizedBox(height: 14),
                        if (values.isNotEmpty) ...[
                          SparklineChart(
                            values: values,
                            color: cyan,
                            spikeIndices: spikeIndices,
                            unitLabel: 'ms',
                            semanticTitle: l10n.stabilityMonitorTitle,
                            height: 92,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _StatChip(
                                label: 'P50',
                                value: '${report!.p50Ms} ms',
                              ),
                              _StatChip(
                                label: 'P95',
                                value: '${report.p95Ms} ms',
                              ),
                              _StatChip(
                                label: l10n.jitterLabel,
                                value: '${report.jitterMs} ms',
                              ),
                              _StatChip(
                                label: l10n.lossLabel,
                                value: '${report.packetLossPercent}%',
                              ),
                              _StatChip(
                                label: isArabic ? 'تقطيع لحظي' : 'Spikes',
                                value: '${report.microDropsCount}',
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: FilledButton.icon(
                              onPressed: viewModel.isMonitoring
                                  ? viewModel.stopStabilityMonitor
                                  : viewModel.startStabilityMonitor,
                              style: viewModel.isMonitoring
                                  ? FilledButton.styleFrom(
                                      backgroundColor:
                                          Theme.of(context).colorScheme.error,
                                      foregroundColor:
                                          Theme.of(context).colorScheme.onError,
                                    )
                                  : null,
                              icon: Icon(
                                viewModel.isMonitoring
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(
                                viewModel.isMonitoring
                                    ? l10n.stopMonitor
                                    : l10n.startMonitor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. DNS Speed Benchmark
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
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
                                Icon(Icons.dns_rounded, color: emerald),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    l10n.dnsBenchmarkTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            FilledButton.tonal(
                              onPressed: viewModel.isBenchmarkingDns
                                  ? null
                                  : viewModel.runDnsBenchmark,
                              child: Text(
                                viewModel.isBenchmarkingDns
                                    ? (isArabic
                                        ? 'جاري الفحص...'
                                        : 'Testing...')
                                    : l10n.runDnsBenchmark,
                              ),
                            ),
                          ],
                        ),
                        if (viewModel.dnsResults.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ...viewModel.dnsResults.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final dns = entry.value;
                            final fastest = idx == 0 && dns.success;
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: fastest
                                    ? emerald.withValues(alpha: 0.18)
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.08),
                                child: Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: fastest ? emerald : null,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      dns.providerName,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (dns.isSystemDns) ...[
                                    const SizedBox(width: 6),
                                    Chip(
                                      label: Text(
                                        isArabic ? 'الحالي' : 'Active',
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(dns.ipAddress),
                              ),
                              trailing: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  dns.success && dns.latencyMs != null
                                      ? '${dns.latencyMs!.toStringAsFixed(1)} ms'
                                      : (isArabic ? 'فشل' : 'Timeout'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: dns.success
                                        ? (fastest ? emerald : cyan)
                                        : coral,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 3. Gaming & Cloud Server Latency
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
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
                                Icon(
                                  Icons.sports_esports_rounded,
                                  color: amber,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    l10n.gamePingTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            FilledButton.tonal(
                              onPressed: viewModel.isPingingGames
                                  ? null
                                  : viewModel.runGameServerPing,
                              child: Text(
                                viewModel.isPingingGames
                                    ? (isArabic
                                        ? 'جاري الفحص...'
                                        : 'Testing...')
                                    : l10n.runGamePing,
                              ),
                            ),
                          ],
                        ),
                        if (viewModel.gameResults.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ...viewModel.gameResults.map(
                            (g) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                g.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(g.region),
                              trailing: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      g.reachable && g.latencyMs != null
                                          ? '${g.latencyMs!.toStringAsFixed(0)} ms'
                                          : (isArabic ? 'غير متاح' : 'N/A'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: !g.reachable
                                            ? coral
                                            : (g.latencyMs! < 75
                                                ? emerald
                                                : (g.latencyMs! < 130
                                                    ? amber
                                                    : coral)),
                                      ),
                                    ),
                                    if (g.jitterMs != null)
                                      Text(
                                        '±${g.jitterMs!.toStringAsFixed(1)} ms',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$label: \u2066$value\u2069',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
