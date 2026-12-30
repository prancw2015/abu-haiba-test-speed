import 'package:material_ui/material_ui.dart';
import 'package:netpulse/domain/models/diagnostic_models.dart';
import 'package:netpulse/l10n/app_localizations.dart';
import 'package:netpulse/ui/core/theme.dart';
import 'package:netpulse/ui/core/widgets/speed_gauge_painter.dart';
import 'package:netpulse/ui/features/wifi_lan/view_models/wifi_lan_view_model.dart';

class WifiLanView extends StatefulWidget {
  const WifiLanView({super.key, required this.viewModel});

  final WifiLanViewModel viewModel;

  @override
  State<WifiLanView> createState() => _WifiLanViewState();
}

class _WifiLanViewState extends State<WifiLanView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.refreshWifiTelemetry();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final t = vm.telemetry;
        final rssi = t?.rssiDbm;
        final rssiNormalized =
            rssi != null ? ((rssi + 100) / 55.0).clamp(0.0, 1.0) : 0.0;
        final cyan = NetPulseColors.cyanFor(context);
        final emerald = NetPulseColors.emeraldFor(context);
        final amber = NetPulseColors.amberFor(context);
        final coral = NetPulseColors.coralFor(context);

        final rssiColor = rssi == null
            ? cyan
            : (rssi >= -60 ? emerald : (rssi >= -72 ? amber : coral));

        final pollingLabel = isArabic
            ? 'تحديث قوة إشارة الواي فاي تلقائياً كل ثانيتين'
            : 'Auto-poll Wi-Fi signal strength every 2 seconds';

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. Live Wi-Fi dBm Analyzer
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.wifi_tethering_rounded, color: cyan),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.wifiAnalyzerTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Tooltip(
                              message: pollingLabel,
                              child: Semantics(
                                label: pollingLabel,
                                toggled: vm.liveSignalPolling,
                                child: Switch(
                                  value: vm.liveSignalPolling,
                                  onChanged: vm.toggleLiveSignalPolling,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (t != null && !t.permissionGranted) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: amber.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic
                                      ? 'يتطلب نظام التشغيل صلاحية الموقع لقراءة اسم شبكة الواي فاي وقوة الإشارة.'
                                      : 'OS requires Location / Nearby Wi-Fi permission to read SSID and RSSI.',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 8),
                                FilledButton.tonal(
                                  onPressed: vm.requestPermissions,
                                  child: Text(l10n.grantWifiPermission),
                                ),
                              ],
                            ),
                          ),
                        ],
                        Row(
                          children: [
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                rssi != null ? '$rssi dBm' : '-- dBm',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: rssiColor,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (t?.signalPercent != null)
                              Chip(
                                label: Text('${t!.signalPercent}%'),
                                visualDensity: VisualDensity.compact,
                              ),
                            const Spacer(),
                            IconButton(
                              tooltip:
                                  isArabic ? 'تحديث القراءة' : 'Refresh Wi-Fi',
                              onPressed: vm.refreshWifiTelemetry,
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ExcludeSemantics(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: rssiNormalized,
                              minHeight: 8,
                              color: rssiColor,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                        if (vm.rssiHistory.length > 1) ...[
                          const SizedBox(height: 12),
                          SparklineChart(
                            values: vm.rssiHistory
                                .map((e) => (e + 100).toDouble())
                                .toList(),
                            color: rssiColor,
                            semanticTitle: l10n.wifiAnalyzerTitle,
                            height: 56,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _InfoBadge(
                              label: 'SSID',
                              value: t?.ssid ?? '--',
                            ),
                            _InfoBadge(
                              label: isArabic ? 'النطاق' : 'Band',
                              value: t?.band ?? '--',
                            ),
                            _InfoBadge(
                              label: isArabic ? 'القناة' : 'Channel',
                              value: t?.channel?.toString() ?? '--',
                            ),
                            _InfoBadge(
                              label: isArabic ? 'سرعة الربط' : 'Link Speed',
                              value: t?.linkSpeedMbps != null
                                  ? '${t!.linkSpeedMbps} Mbps'
                                  : '--',
                            ),
                            _InfoBadge(
                              label: isArabic ? 'المعيار' : 'Standard',
                              value: t?.wifiStandard ?? '--',
                            ),
                            _InfoBadge(
                              label: isArabic ? 'البوابة' : 'Gateway',
                              value: t?.gatewayIp ?? '--',
                            ),
                            _InfoBadge(
                              label: 'Local IP',
                              value: t?.localIp ?? '--',
                            ),
                            _InfoBadge(
                              label: 'DNS',
                              value: (t?.dnsServers.isNotEmpty ?? false)
                                  ? t!.dnsServers.join(', ')
                                  : '--',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. LAN Router Device Scanner
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.router_rounded, color: emerald),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.lanScannerTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isArabic
                              ? 'يفحص الشبكة الفرعية المحلية لاكتشاف الراوتر والأجهزة النشطة المتصلة وزمن استجابتها.'
                              : 'Scans the active local subnet to discover the router and connected devices with response latency.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.74),
                              ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: FilledButton.icon(
                              onPressed: vm.isScanningLan
                                  ? vm.stopLanScan
                                  : vm.startLanScan,
                              icon: Icon(
                                vm.isScanningLan
                                    ? Icons.stop_rounded
                                    : Icons.radar_rounded,
                              ),
                              label: Text(
                                vm.isScanningLan
                                    ? '${l10n.scanningLan} ${(vm.scanProgress * 100).round()}%'
                                    : l10n.scanLanBtn,
                              ),
                            ),
                          ),
                        ),
                        if (vm.isScanningLan) ...[
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: vm.scanProgress),
                        ],
                        if (vm.devices.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            isArabic
                                ? 'الأجهزة المكتشفة: ${vm.devices.length}'
                                : 'Discovered Devices: ${vm.devices.length}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          ...vm.devices.map(
                            (d) => _LanDeviceTile(
                              device: d,
                              isArabic: isArabic,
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

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                value,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanDeviceTile extends StatelessWidget {
  const _LanDeviceTile({required this.device, required this.isArabic});
  final LanDevice device;
  final bool isArabic;

  IconData _iconForType(LanDeviceType type) {
    return switch (type) {
      LanDeviceType.router => Icons.router_rounded,
      LanDeviceType.phone => Icons.smartphone_rounded,
      LanDeviceType.computer => Icons.laptop_mac_rounded,
      LanDeviceType.tv => Icons.tv_rounded,
      LanDeviceType.printer => Icons.print_rounded,
      LanDeviceType.iot => Icons.sensors_rounded,
      LanDeviceType.unknown => Icons.devices_other_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final emerald = NetPulseColors.emeraldFor(context);
    final cyan = NetPulseColors.cyanFor(context);

    final subtitleParts = <String>[
      device.ip,
      if (device.vendor != null) device.vendor!,
      if (device.mac != null) device.mac!,
      if (device.openPorts.isNotEmpty) 'Ports: ${device.openPorts.join(",")}',
    ];

    final title = device.hostname ??
        device.vendor ??
        (device.isGateway
            ? (isArabic ? 'الراوتر (Gateway)' : 'Router Gateway')
            : (isArabic ? 'جهاز متصل' : 'Connected Device'));

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: device.isGateway
            ? emerald.withValues(alpha: 0.16)
            : cyan.withValues(alpha: 0.14),
        child: Icon(
          _iconForType(device.deviceType),
          color: device.isGateway ? emerald : cyan,
        ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          if (device.isCurrentDevice) ...[
            const SizedBox(width: 6),
            Chip(
              label: Text(
                isArabic ? 'جهازك' : 'This Device',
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
        child: Text(
          subtitleParts.join(' • '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
      ),
      trailing: device.latencyMs != null
          ? Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '${device.latencyMs!.toStringAsFixed(1)} ms',
                style: TextStyle(
                  color: emerald,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            )
          : null,
    );
  }
}
