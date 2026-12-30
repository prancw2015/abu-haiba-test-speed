import 'package:material_ui/material_ui.dart';
import 'package:netpulse/domain/models/bufferbloat_report.dart';
import 'package:netpulse/domain/models/experience_score.dart';
import 'package:netpulse/domain/models/network_diagnosis.dart';
import 'package:netpulse/domain/models/speed_test_result.dart';
import 'package:netpulse/domain/models/test_mode.dart';
import 'package:netpulse/domain/models/wifi_telemetry.dart';
import 'package:netpulse/l10n/app_localizations.dart';
import 'package:netpulse/ui/core/theme.dart';
import 'package:netpulse/ui/core/widgets/report_card_sheet.dart';
import 'package:netpulse/ui/core/widgets/speed_gauge_painter.dart';
import 'package:netpulse/ui/features/speed_test/view_models/speed_test_view_model.dart';

class SpeedTestView extends StatefulWidget {
  const SpeedTestView({super.key, required this.viewModel});

  final SpeedTestViewModel viewModel;

  @override
  State<SpeedTestView> createState() => _SpeedTestViewState();
}

class _SpeedTestViewState extends State<SpeedTestView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.refreshTelemetry();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final telemetry = vm.telemetry;
        final progress = vm.progress;
        final result = vm.lastResult;

        final displayMbps = vm.isRunning
            ? (progress?.currentMbps ?? 0)
            : (result?.downloadMbps ?? 0);

        final accentColor = switch (vm.phase) {
          SpeedTestPhase.upload => NetPulseColors.emeraldFor(context),
          SpeedTestPhase.bufferbloatAnalysis => NetPulseColors.amberFor(context),
          SpeedTestPhase.failed => NetPulseColors.coralFor(context),
          _ => NetPulseColors.cyanFor(context),
        };

        final phaseLabel = _phaseLabel(l10n, vm.phase, isArabic);
        final usedMb = vm.isRunning
            ? ((progress?.bytesUsed ?? 0) / (1024 * 1024))
            : (result?.totalMegabytesUsed ?? 0);

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _NetworkTelemetryHeader(
                  telemetry: telemetry,
                  isArabic: isArabic,
                  serverLabel: l10n.serverNodeLabel,
                  servers: vm.availableServers
                      .map((s) => (id: s.id, name: s.name(isArabic)))
                      .toList(),
                  selectedServerId: vm.selectedServer.id,
                  onServerChanged: vm.isRunning ? null : vm.selectServer,
                  onRefresh: vm.refreshTelemetry,
                ),
                const SizedBox(height: 14),
                _ModeSelector(
                  selected: vm.mode,
                  ecoCapMb: vm.ecoCapMb,
                  enabled: !vm.isRunning,
                  l10n: l10n,
                  onSelect: vm.setMode,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                    child: Column(
                      children: [
                        SpeedGauge(
                          mbps: displayMbps,
                          phaseLabel: phaseLabel,
                          progress: vm.isRunning
                              ? (progress?.progressFraction ?? 0)
                              : 0,
                          accentColor: accentColor,
                          subLabel: vm.mode == SpeedTestMode.eco
                              ? '${usedMb.toStringAsFixed(1)} / ${vm.ecoCapMb} MB'
                              : (usedMb > 0
                                  ? '${l10n.dataUsedLabel}: ${usedMb.toStringAsFixed(1)} MB'
                                  : null),
                        ),
                        if (vm.isRunning &&
                            (progress?.liveSamples.isNotEmpty ?? false)) ...[
                          const SizedBox(height: 8),
                          SparklineChart(
                            values: progress!.liveSamples,
                            color: accentColor,
                            unitLabel: 'Mbps',
                            semanticTitle: l10n.downloadLabel,
                            height: 54,
                          ),
                        ] else if (!vm.isRunning &&
                            result != null &&
                            result.downloadSamples.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SparklineChart(
                            values: result.downloadSamples,
                            color: NetPulseColors.cyanFor(context),
                            unitLabel: 'Mbps',
                            semanticTitle: l10n.downloadLabel,
                            height: 54,
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (vm.errorMessage != null) ...[
                          Semantics(
                            liveRegion: true,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .error
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                vm.errorMessage!,
                                style: TextStyle(
                                  color: NetPulseColors.coralFor(context),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                        SizedBox(
                          width: double.infinity,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: FilledButton.icon(
                              onPressed:
                                  vm.isRunning ? vm.cancelTest : vm.startTest,
                              style: FilledButton.styleFrom(
                                backgroundColor: vm.isRunning
                                    ? Theme.of(context).colorScheme.error
                                    : Theme.of(context).colorScheme.primary,
                                foregroundColor: vm.isRunning
                                    ? Theme.of(context).colorScheme.onError
                                    : Theme.of(context).colorScheme.onPrimary,
                              ),
                              icon: Icon(
                                vm.isRunning
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(
                                vm.isRunning ? l10n.stopTest : l10n.startTest,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _MetricsGrid(
                  l10n: l10n,
                  downloadMbps: vm.isRunning
                      ? progress?.downloadMbps
                      : result?.downloadMbps,
                  uploadMbps:
                      vm.isRunning ? progress?.uploadMbps : result?.uploadMbps,
                  idlePingMs:
                      vm.isRunning ? progress?.idlePingMs : result?.idlePingMs,
                  jitterMs:
                      vm.isRunning ? progress?.jitterMs : result?.jitterMs,
                  lossPercent: vm.isRunning
                      ? progress?.packetLossPercent
                      : result?.packetLossPercent,
                  loadedPingMs: vm.isRunning
                      ? progress?.liveLoadedPingMs
                      : result?.bufferbloat.maxDeltaMs,
                  isDeltaOnFinal: !vm.isRunning && result != null,
                ),
                if (result != null) ...[
                  const SizedBox(height: 16),
                  _BufferbloatCard(
                    report: result.bufferbloat,
                    l10n: l10n,
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: 14),
                  _ExperienceScoreCard(
                    score: result.experience,
                    l10n: l10n,
                  ),
                  const SizedBox(height: 14),
                  _SmartDoctorCard(
                    diagnosis: result.diagnosis,
                    l10n: l10n,
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 50),
                    child: OutlinedButton.icon(
                      onPressed: () => _openShareSheet(context, result, isArabic),
                      icon: const Icon(Icons.assignment_turned_in_rounded),
                      label: Text(l10n.shareReportBtn),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _openShareSheet(
    BuildContext context,
    SpeedTestResult result,
    bool isArabic,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportCardSheet(result: result, isArabic: isArabic),
    );
  }

  String _phaseLabel(
    AppLocalizations l10n,
    SpeedTestPhase phase,
    bool isArabic,
  ) {
    return switch (phase) {
      SpeedTestPhase.idle => isArabic ? 'جاهز للقياس' : 'Ready',
      SpeedTestPhase.probingNetwork =>
        isArabic ? 'فحص الشبكة...' : 'Checking network...',
      SpeedTestPhase.pingIdle => l10n.testingPhaseIdlePing,
      SpeedTestPhase.download => l10n.testingPhaseDownload,
      SpeedTestPhase.upload => l10n.testingPhaseUpload,
      SpeedTestPhase.bufferbloatAnalysis => l10n.testingPhaseBufferbloat,
      SpeedTestPhase.completed => isArabic ? 'اكتمل الفحص' : 'Completed',
      SpeedTestPhase.failed => isArabic ? 'تعذر القياس' : 'Failed',
    };
  }
}

class _NetworkTelemetryHeader extends StatelessWidget {
  const _NetworkTelemetryHeader({
    required this.telemetry,
    required this.isArabic,
    required this.serverLabel,
    required this.servers,
    required this.selectedServerId,
    required this.onServerChanged,
    required this.onRefresh,
  });

  final WifiTelemetry? telemetry;
  final bool isArabic;
  final String serverLabel;
  final List<({String id, String name})> servers;
  final String selectedServerId;
  final void Function(String)? onServerChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = telemetry;
    final ispLabel = t?.ispName ?? t?.displayNetworkLabel ?? '...';
    final rssiText = t?.rssiDbm != null ? '\u2066${t!.rssiDbm} dBm\u2069' : null;
    final bandText = t?.band != null ? '\u2066${t!.band}\u2069' : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  (t?.isWifi ?? true)
                      ? Icons.wifi_rounded
                      : Icons.signal_cellular_alt_rounded,
                  color: NetPulseColors.cyanFor(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ispLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        [
                          if (t?.ssid != null && t!.ssid != ispLabel) t.ssid!,
                          ?rssiText,
                          ?bandText,
                          if (t?.publicIp != null) '\u2066${t!.publicIp!}\u2069',
                        ].join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.74),
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: isArabic ? 'تحديث الشبكة' : 'Refresh network',
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            if (servers.isNotEmpty) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedServerId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: serverLabel,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.dns_rounded, size: 18),
                ),
                items: servers
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(
                          s.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onServerChanged == null
                    ? null
                    : (val) {
                        if (val != null) onServerChanged!(val);
                      },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({
    required this.selected,
    required this.ecoCapMb,
    required this.enabled,
    required this.l10n,
    required this.onSelect,
  });

  final SpeedTestMode selected;
  final int ecoCapMb;
  final bool enabled;
  final AppLocalizations l10n;
  final void Function(SpeedTestMode) onSelect;

  @override
  Widget build(BuildContext context) {
    final emerald = NetPulseColors.emeraldFor(context);
    return Column(
      children: [
        SegmentedButton<SpeedTestMode>(
          segments: [
            ButtonSegment(
              value: SpeedTestMode.standard,
              label: Text(l10n.modeStandard),
              icon: const Icon(Icons.speed_rounded, size: 18),
            ),
            ButtonSegment(
              value: SpeedTestMode.eco,
              label: Text(l10n.modeEco),
              icon: const Icon(Icons.eco_rounded, size: 18),
            ),
            ButtonSegment(
              value: SpeedTestMode.gaming,
              label: Text(l10n.modeGaming),
              icon: const Icon(Icons.sports_esports_rounded, size: 18),
            ),
          ],
          selected: {selected},
          onSelectionChanged: enabled ? (set) => onSelect(set.first) : null,
        ),
        if (selected == SpeedTestMode.eco) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: emerald.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.data_saver_on_rounded,
                  size: 16,
                  color: emerald,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    l10n.ecoCapBanner(ecoCapMb),
                    style: TextStyle(
                      color: emerald,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.l10n,
    this.downloadMbps,
    this.uploadMbps,
    this.idlePingMs,
    this.jitterMs,
    this.lossPercent,
    this.loadedPingMs,
    required this.isDeltaOnFinal,
  });

  final AppLocalizations l10n;
  final double? downloadMbps;
  final double? uploadMbps;
  final double? idlePingMs;
  final double? jitterMs;
  final double? lossPercent;
  final double? loadedPingMs;
  final bool isDeltaOnFinal;

  @override
  Widget build(BuildContext context) {
    final hasLossIssue = (lossPercent ?? 0) >= 1.0;
    final items = [
      (
        label: l10n.downloadLabel,
        value: downloadMbps != null
            ? '${downloadMbps!.toStringAsFixed(1)} Mbps'
            : '--',
        color: NetPulseColors.cyanFor(context),
        icon: Icons.download_rounded,
      ),
      (
        label: l10n.uploadLabel,
        value:
            uploadMbps != null ? '${uploadMbps!.toStringAsFixed(1)} Mbps' : '--',
        color: NetPulseColors.emeraldFor(context),
        icon: Icons.upload_rounded,
      ),
      (
        label: l10n.pingLabel,
        value:
            idlePingMs != null ? '${idlePingMs!.toStringAsFixed(0)} ms' : '--',
        color: NetPulseColors.indigoFor(context),
        icon: Icons.network_ping_rounded,
      ),
      (
        label: l10n.jitterLabel,
        value: jitterMs != null ? '${jitterMs!.toStringAsFixed(1)} ms' : '--',
        color: NetPulseColors.amberFor(context),
        icon: Icons.graphic_eq_rounded,
      ),
      (
        label: l10n.lossLabel,
        value:
            lossPercent != null ? '${lossPercent!.toStringAsFixed(1)}%' : '--',
        color: hasLossIssue
            ? NetPulseColors.coralFor(context)
            : NetPulseColors.emeraldFor(context),
        icon: hasLossIssue
            ? Icons.warning_amber_rounded
            : Icons.check_circle_outline_rounded,
      ),
      (
        label: l10n.loadedPingLabel,
        value: loadedPingMs != null
            ? (isDeltaOnFinal
                ? '+${loadedPingMs!.toStringAsFixed(0)} ms'
                : '${loadedPingMs!.toStringAsFixed(0)} ms')
            : '--',
        color: NetPulseColors.amberFor(context),
        icon: Icons.speed_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 620 ? 3 : 2;
        const spacing = 10.0;
        final cardWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((item) {
            return SizedBox(
              width: cardWidth,
              child: MergeSemantics(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(item.icon, size: 15, color: item.color),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.label,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            item.value,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _BufferbloatCard extends StatelessWidget {
  const _BufferbloatCard({
    required this.report,
    required this.l10n,
    required this.isArabic,
  });

  final BufferbloatReport report;
  final AppLocalizations l10n;
  final bool isArabic;

  Color _gradeColor(BuildContext context, BufferbloatGrade g) {
    return switch (g) {
      BufferbloatGrade.aPlus ||
      BufferbloatGrade.a =>
        NetPulseColors.emeraldFor(context),
      BufferbloatGrade.b => NetPulseColors.cyanFor(context),
      BufferbloatGrade.c => NetPulseColors.amberFor(context),
      BufferbloatGrade.d ||
      BufferbloatGrade.f =>
        NetPulseColors.coralFor(context),
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _gradeColor(context, report.grade);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l10n.bufferbloatTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Semantics(
                  label: '${l10n.bufferbloatTitle}: ${report.grade.label}',
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      report.grade.label,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _LatencyPill(
                    label: l10n.bufferbloatIdle,
                    value: '${report.idlePingMs.round()} ms',
                    delta: null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LatencyPill(
                    label: l10n.bufferbloatDownloadLoad,
                    value: '${report.downloadLoadedPingMs.round()} ms',
                    delta: '+${report.downloadLatencyDeltaMs.round()} ms',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LatencyPill(
                    label: l10n.bufferbloatUploadLoad,
                    value: '${report.uploadLoadedPingMs.round()} ms',
                    delta: '+${report.uploadLatencyDeltaMs.round()} ms',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              isArabic
                  ? 'كلما قل الفرق بين بينج السكون والضغط، كان الراوتر أفضل في منع اللاج وقت تحميل الآخرين.'
                  : 'Lower latency increase under load means your router prevents lag spikes when others stream or download.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.75),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatencyPill extends StatelessWidget {
  const _LatencyPill({
    required this.label,
    required this.value,
    this.delta,
  });

  final String label;
  final String value;
  final String? delta;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                value,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            if (delta != null)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  delta!,
                  style: TextStyle(
                    color: NetPulseColors.amberFor(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExperienceScoreCard extends StatelessWidget {
  const _ExperienceScoreCard({required this.score, required this.l10n});

  final ExperienceScore score;
  final AppLocalizations l10n;

  String _ratingText(ExperienceRating r) {
    return switch (r) {
      ExperienceRating.excellent => l10n.ratingExcellent,
      ExperienceRating.good => l10n.ratingGood,
      ExperienceRating.fair => l10n.ratingFair,
      ExperienceRating.poor => l10n.ratingPoor,
    };
  }

  Color _ratingColor(BuildContext context, ExperienceRating r) {
    return switch (r) {
      ExperienceRating.excellent => NetPulseColors.emeraldFor(context),
      ExperienceRating.good => NetPulseColors.cyanFor(context),
      ExperienceRating.fair => NetPulseColors.amberFor(context),
      ExperienceRating.poor => NetPulseColors.coralFor(context),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.experienceTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            _ExperienceRow(
              icon: Icons.sports_esports_rounded,
              title: l10n.gamingLabel,
              score: score.gamingScore,
              ratingLabel: _ratingText(score.gamingRating),
              color: _ratingColor(context, score.gamingRating),
            ),
            const SizedBox(height: 10),
            _ExperienceRow(
              icon: Icons.video_call_rounded,
              title: l10n.videoCallsLabel,
              score: score.videoCallScore,
              ratingLabel: _ratingText(score.videoCallRating),
              color: _ratingColor(context, score.videoCallRating),
            ),
            const SizedBox(height: 10),
            _ExperienceRow(
              icon: Icons.live_tv_rounded,
              title: l10n.streamingLabel,
              score: score.streamingScore,
              ratingLabel: _ratingText(score.streamingRating),
              color: _ratingColor(context, score.streamingRating),
              subtitle: l10n.streamsSupported(
                score.max4kStreams,
                score.max1080pStreams,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExperienceRow extends StatelessWidget {
  const _ExperienceRow({
    required this.icon,
    required this.title,
    required this.score,
    required this.ratingLabel,
    required this.color,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final int score;
  final String ratingLabel;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                '$ratingLabel ($score%)',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: score / 100.0,
                minHeight: 7,
                color: color,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.1),
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.74),
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SmartDoctorCard extends StatelessWidget {
  const _SmartDoctorCard({
    required this.diagnosis,
    required this.l10n,
    required this.isArabic,
  });

  final NetworkDiagnosis diagnosis;
  final AppLocalizations l10n;
  final bool isArabic;

  Color _severityColor(BuildContext context, DiagnosisSeverity s) {
    return switch (s) {
      DiagnosisSeverity.healthy => NetPulseColors.emeraldFor(context),
      DiagnosisSeverity.info => NetPulseColors.cyanFor(context),
      DiagnosisSeverity.warning => NetPulseColors.amberFor(context),
      DiagnosisSeverity.critical => NetPulseColors.coralFor(context),
    };
  }

  IconData _severityIcon(DiagnosisSeverity s) {
    return switch (s) {
      DiagnosisSeverity.healthy => Icons.check_circle_rounded,
      DiagnosisSeverity.info => Icons.info_rounded,
      DiagnosisSeverity.warning => Icons.warning_amber_rounded,
      DiagnosisSeverity.critical => Icons.error_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.medical_services_rounded,
                  color: NetPulseColors.cyanFor(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.doctorTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...diagnosis.issues.map((issue) {
              final c = _severityColor(context, issue.severity);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_severityIcon(issue.severity), size: 18, color: c),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            issue.title(isArabic),
                            style: TextStyle(
                              color: c,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      issue.cause(isArabic),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${isArabic ? "الحل المقترح: " : "Suggested Fix: "}${issue.fix(isArabic)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
