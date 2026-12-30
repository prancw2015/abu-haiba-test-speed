import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class SpeedGauge extends StatelessWidget {
  const SpeedGauge({
    super.key,
    required this.mbps,
    required this.phaseLabel,
    required this.progress,
    required this.accentColor,
    this.maxScaleMbps = 250,
    this.subLabel,
  });

  final double mbps;
  final String phaseLabel;
  final double progress;
  final Color accentColor;
  final double maxScaleMbps;
  final String? subLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semanticDesc = [
      phaseLabel,
      '${mbps.toStringAsFixed(1)} Mbps',
      ?subLabel,
      if (progress > 0 && progress < 1) '${(progress * 100).round()}%',
    ].join(', ');

    return Semantics(
      label: semanticDesc,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 260, minHeight: 240),
        child: SizedBox(
          width: 260,
          child: CustomPaint(
            painter: _SpeedGaugePainter(
              mbps: mbps,
              maxScaleMbps: maxScaleMbps,
              progress: progress,
              accentColor: accentColor,
              trackColor:
                  isDark ? const Color(0xFF1F2E4D) : const Color(0xFFE2E8F0),
              tickColor:
                  isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          mbps.toStringAsFixed(mbps >= 100 ? 0 : 1),
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Mbps',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 190),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          phaseLabel,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (subLabel != null) ...[
                        const SizedBox(height: 6),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            subLabel!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.78,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedGaugePainter extends CustomPainter {
  const _SpeedGaugePainter({
    required this.mbps,
    required this.maxScaleMbps,
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.tickColor,
  });

  final double mbps;
  final double maxScaleMbps;
  final double progress;
  final Color accentColor;
  final Color trackColor;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 8);
    final radius = math.min(size.width, size.height) / 2 - 18;
    const startAngle = math.pi * 0.78;
    const sweepTotal = math.pi * 1.44;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);

    final dynamicMax = math.max(maxScaleMbps, mbps * 1.15);
    final normalized = mbps <= 0
        ? 0.0
        : (math.log(1 + mbps) / math.log(1 + dynamicMax)).clamp(0.0, 1.0);

    if (normalized > 0.005) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(
        rect,
        startAngle,
        sweepTotal * normalized,
        false,
        glowPaint,
      );

      final activePaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepTotal,
          colors: [
            accentColor.withValues(alpha: 0.7),
            accentColor,
          ],
          transform: const GradientRotation(startAngle),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        startAngle,
        sweepTotal * normalized,
        false,
        activePaint,
      );
    }

    if (progress > 0 && progress < 1) {
      final progressPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + 14),
        startAngle,
        sweepTotal * progress.clamp(0.0, 1.0),
        false,
        progressPaint,
      );
    }

    final tickPaint = Paint()
      ..color = tickColor.withValues(alpha: 0.55)
      ..strokeWidth = 1.5;
    const tickCount = 24;
    for (var i = 0; i <= tickCount; i++) {
      final angle = startAngle + (sweepTotal * (i / tickCount));
      final inner = radius - (i % 4 == 0 ? 22 : 16);
      final outer = radius - 11;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedGaugePainter oldDelegate) {
    return oldDelegate.mbps != mbps ||
        oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}

class SparklineChart extends StatelessWidget {
  const SparklineChart({
    super.key,
    required this.values,
    required this.color,
    this.height = 72,
    this.spikeIndices = const {},
    this.unitLabel = '',
    this.semanticTitle,
  });

  final List<double> values;
  final Color color;
  final double height;
  final Set<int> spikeIndices;
  final String unitLabel;
  final String? semanticTitle;

  @override
  Widget build(BuildContext context) {
    final latest =
        values.isNotEmpty ? values.last.toStringAsFixed(1) : '0';
    final minVal =
        values.isNotEmpty ? values.reduce(math.min).toStringAsFixed(1) : '0';
    final maxVal =
        values.isNotEmpty ? values.reduce(math.max).toStringAsFixed(1) : '0';
    final unitSuffix = unitLabel.isNotEmpty ? ' $unitLabel' : '';
    final summary = [
      ?semanticTitle,
      '${values.length} samples',
      'latest $latest$unitSuffix',
      'range $minVal to $maxVal$unitSuffix',
      if (spikeIndices.isNotEmpty) '${spikeIndices.length} spikes',
    ].join(', ');

    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _SparklinePainter(
            values: values,
            color: color,
            spikeIndices: spikeIndices,
            gridColor: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.08),
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.color,
    required this.spikeIndices,
    required this.gridColor,
  });

  final List<double> values;
  final Color color;
  final Set<int> spikeIndices;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      gridPaint,
    );

    if (values.isEmpty) return;

    final maxVal = math.max(1.0, values.reduce(math.max) * 1.15);
    final path = Path();
    final fillPath = Path();
    final stepX =
        values.length > 1 ? size.width / (values.length - 1) : size.width;

    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1 ? size.width / 2 : i * stepX;
      final normalized = (values[i] / maxVal).clamp(0.0, 1.0);
      final y = size.height - 6 - normalized * (size.height - 12);
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    if (values.length > 1) {
      fillPath.lineTo((values.length - 1) * stepX, size.height);
      fillPath.close();
      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(fillPath, fillPaint);
    }

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Differentiate spikes via diamond marker shape + color (WCAG 1.4.1)
    final spikeFill = Paint()..color = const Color(0xFFEF4444);
    final spikeStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final idx in spikeIndices) {
      if (idx >= 0 && idx < values.length) {
        final x = values.length == 1 ? size.width / 2 : idx * stepX;
        final normalized = (values[idx] / maxVal).clamp(0.0, 1.0);
        final y = size.height - 6 - normalized * (size.height - 12);
        const r = 4.6;
        final diamond = Path()
          ..moveTo(x, y - r)
          ..lineTo(x + r, y)
          ..lineTo(x, y + r)
          ..lineTo(x - r, y)
          ..close();
        canvas.drawPath(diamond, spikeFill);
        canvas.drawPath(diamond, spikeStroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.spikeIndices != spikeIndices;
  }
}
