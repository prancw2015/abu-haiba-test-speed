import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:netpulse/data/services/app_updater_service.dart';
import 'package:netpulse/l10n/app_localizations.dart';
import 'package:netpulse/ui/core/theme.dart';
import 'package:netpulse/ui/features/settings/view_models/settings_view_model.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({
    super.key,
    required this.viewModel,
    required this.onClearHistory,
  });

  final SettingsViewModel viewModel;
  final Future<void> Function() onClearHistory;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _customServerCtrl;
  late final TextEditingController _cloudUrlCtrl;

  @override
  void initState() {
    super.initState();
    _customServerCtrl = TextEditingController(
      text: widget.viewModel.settings.customServerBaseUrl,
    );
    _cloudUrlCtrl = TextEditingController(
      text: widget.viewModel.settings.cloudBackendUrl,
    );
  }

  @override
  void dispose() {
    _customServerCtrl.dispose();
    _cloudUrlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cyan = NetPulseColors.cyanFor(context);
    final coral = NetPulseColors.coralFor(context);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final schedule = vm.schedule;
        final settings = vm.settings;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. In-App Online Updater Card (GitHub Releases)
                _OnlineUpdaterCard(vm: vm, l10n: l10n),
                const SizedBox(height: 14),

                // 2. Background Scheduler Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.auto_mode_rounded, color: cyan),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.schedulerTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.enableSchedule),
                          value: schedule.enabled,
                          onChanged: (val) => vm.updateSchedule(
                            schedule.copyWith(enabled: val),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.intervalLabel,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [1, 3, 6, 12, 24]
                              .map(
                                (hours) => ChoiceChip(
                                  label: Text(
                                    isArabic ? 'كل $hours س' : 'Every ${hours}h',
                                  ),
                                  selected: schedule.intervalHours == hours,
                                  onSelected: (_) => vm.updateSchedule(
                                    schedule.copyWith(intervalHours: hours),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.wifiOnlyLabel),
                          value: schedule.wifiOnly,
                          onChanged: (val) => vm.updateSchedule(
                            schedule.copyWith(wifiOnly: val),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.ecoOnlyLabel),
                          value: schedule.ecoModeOnly,
                          onChanged: (val) => vm.updateSchedule(
                            schedule.copyWith(ecoModeOnly: val),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.quietHoursLabel),
                          value: schedule.quietHoursEnabled,
                          onChanged: (val) => vm.updateSchedule(
                            schedule.copyWith(quietHoursEnabled: val),
                          ),
                        ),
                        if (schedule.lastRunAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${isArabic ? "آخر فحص تلقائي:" : "Last scheduled run:"} '
                            '\u2066${DateFormat("yyyy-MM-dd HH:mm").format(schedule.lastRunAt!)}\u2069',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (vm.statusMessage != null) ...[
                          const SizedBox(height: 8),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              vm.statusMessage!,
                              style: TextStyle(
                                color: cyan,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: FilledButton.tonalIcon(
                              onPressed: vm.runningScheduledNow
                                  ? null
                                  : vm.runScheduledCheckNow,
                              icon: vm.runningScheduledNow
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.play_circle_outline_rounded,
                                    ),
                              label: Text(l10n.runScheduledNow),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 3. App Preferences & Custom/Cloud Servers
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsTitle,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Text(l10n.languageLabel),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'ar',
                                  label: Text('العربية'),
                                ),
                                ButtonSegment(
                                  value: 'en',
                                  label: Text('English'),
                                ),
                              ],
                              selected: {settings.localeCode},
                              onSelectionChanged: (s) => vm.setLocale(s.first),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Text(l10n.themeLabel),
                            SegmentedButton<String>(
                              segments: [
                                ButtonSegment(
                                  value: 'dark',
                                  label: Text(isArabic ? 'داكن' : 'Dark'),
                                ),
                                ButtonSegment(
                                  value: 'light',
                                  label: Text(isArabic ? 'فاتح' : 'Light'),
                                ),
                              ],
                              selected: {
                                settings.themeMode == 'light' ? 'light' : 'dark'
                              },
                              onSelectionChanged: (s) =>
                                  vm.setThemeMode(s.first),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          label: l10n.ecoCapSetting,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.ecoCapSetting}: ${settings.ecoCapMb} MB',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Slider(
                                value:
                                    settings.ecoCapMb.toDouble().clamp(5, 25),
                                min: 5,
                                max: 25,
                                divisions: 4,
                                label: '${settings.ecoCapMb} MB',
                                semanticFormatterCallback: (v) =>
                                    '${v.round()} MB',
                                onChanged: (v) => vm.setEcoCapMb(v.round()),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _customServerCtrl,
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: l10n.customServerUrlLabel,
                            hintText: 'https://your-speed-server.run.app',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            suffixIcon: IconButton(
                              tooltip: isArabic
                                  ? 'حفظ رابط الخادم المخصص'
                                  : 'Save custom speed server URL',
                              icon: const Icon(Icons.save_rounded),
                              onPressed: () {
                                vm.setCustomServerUrl(_customServerCtrl.text);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isArabic
                                          ? 'تم حفظ رابط الخادم المخصص'
                                          : 'Custom server URL saved',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.cloudSyncLabel),
                          value: settings.cloudSyncEnabled,
                          onChanged: (val) => vm.setCloudSync(enabled: val),
                        ),
                        if (settings.cloudSyncEnabled) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _cloudUrlCtrl,
                            textDirection: TextDirection.ltr,
                            keyboardType: TextInputType.url,
                            decoration: InputDecoration(
                              labelText: l10n.cloudBackendUrlLabel,
                              hintText: 'https://your-cloud-run-url.run.app',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              suffixIcon: IconButton(
                                tooltip: isArabic
                                    ? 'حفظ رابط الخادم السحابي'
                                    : 'Save cloud backend URL',
                                icon: const Icon(Icons.save_rounded),
                                onPressed: () {
                                  vm.setCloudSync(url: _cloudUrlCtrl.text);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isArabic
                                            ? 'تم حفظ رابط المزامنة السحابية'
                                            : 'Cloud backend URL saved',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _confirmClear(context, isArabic, l10n),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: coral,
                                side: BorderSide(
                                  color: coral.withValues(alpha: 0.6),
                                ),
                              ),
                              icon: const Icon(Icons.delete_sweep_rounded),
                              label: Text(l10n.clearHistoryBtn),
                            ),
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
      },
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    bool isArabic,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.clearHistoryBtn),
        content: Text(
          isArabic
              ? 'هل أنت متأكد من حذف جميع سجلات القياس المحفوظة؟'
              : 'Are you sure you want to delete all saved speed test history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.onClearHistory();
    }
  }
}

class _OnlineUpdaterCard extends StatelessWidget {
  const _OnlineUpdaterCard({required this.vm, required this.l10n});

  final SettingsViewModel vm;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final emerald = NetPulseColors.emeraldFor(context);
    final coral = NetPulseColors.coralFor(context);
    final status = vm.updateStatus;
    final info = vm.availableUpdate;

    final subtitle = switch (status) {
      UpdateStatus.idle => l10n.updateIdleHint,
      UpdateStatus.checking => l10n.updateChecking,
      UpdateStatus.upToDate => l10n.updateUpToDate,
      UpdateStatus.available => l10n.updateAvailable(info?.versionName ?? ''),
      UpdateStatus.readyToInstall => l10n.updateReady(info?.versionName ?? ''),
      UpdateStatus.downloading => vm.downloadDetail,
      UpdateStatus.error => vm.updateError ?? 'Update error',
    };

    final subtitleColor = switch (status) {
      UpdateStatus.available ||
      UpdateStatus.readyToInstall ||
      UpdateStatus.upToDate =>
        emerald,
      UpdateStatus.error => coral,
      _ => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.72),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.system_update_rounded, color: emerald),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.appUpdateCardTitle,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              l10n.currentVersionLabel(vm.currentVersion),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Semantics(
              liveRegion: true,
              child: Text(
                subtitle,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (status == UpdateStatus.downloading) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (vm.downloadProgress / 100.0).clamp(0.0, 1.0),
                  minHeight: 7,
                  color: emerald,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: OutlinedButton(
                    onPressed: vm.cancelAppUpdate,
                    child: Text(l10n.cancelUpdateBtn),
                  ),
                ),
              ),
            ] else if (status == UpdateStatus.readyToInstall && info != null) ...[
              SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FilledButton.icon(
                    onPressed: vm.installReadyUpdate,
                    icon: const Icon(Icons.install_mobile_rounded),
                    label: Text(l10n.installNowBtn(info.versionName)),
                  ),
                ),
              ),
            ] else if (status == UpdateStatus.available && info != null) ...[
              if (info.releaseNotes.isNotEmpty) ...[
                Text(
                  info.releaseNotes,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FilledButton.icon(
                    onPressed: vm.startAppUpdate,
                    icon: const Icon(Icons.system_update_alt_rounded),
                    label: Text(l10n.updateNowBtn(info.versionName)),
                  ),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FilledButton.icon(
                    onPressed: status == UpdateStatus.checking
                        ? null
                        : () => vm.checkForUpdate(),
                    icon: status == UpdateStatus.checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.system_update_alt_rounded),
                    label: Text(
                      status == UpdateStatus.checking
                          ? l10n.checkingBtn
                          : l10n.checkUpdatesBtn,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              l10n.updateAutoFooter,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.65),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
