import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_1_math.dart';

/// Interactive Probability Distributions Simulator for ST-1.
class St1Simulation extends StatefulWidget {
  const St1Simulation({super.key});

  @override
  State<St1Simulation> createState() => _St1SimulationState();
}

class _St1SimulationState extends State<St1Simulation> {
  DistributionId _distId = DistributionId.normal;
  late Map<String, double> _values =
      Map<String, double>.from(st1Distributions[_distId]!.defaults);
  double? _inspectedX;
  int? _inspectedK;

  DistributionConfig get _config => st1Distributions[_distId]!;

  void _selectDistribution(DistributionId next) {
    if (next == _distId) return;
    setState(() {
      _distId = next;
      _values = Map<String, double>.from(st1Distributions[next]!.defaults);
      _inspectedX = null;
      _inspectedK = null;
    });
  }

  void _resetDefaults() {
    setState(() {
      _values = Map<String, double>.from(_config.defaults);
      _inspectedX = null;
      _inspectedK = null;
    });
  }

  void _onSliderChanged(String key, double value) {
    setState(() {
      _values = _config.normalize({..._values, key: value}, key);
      if (key == 'k') {
        _inspectedK = _values['k']?.round();
      } else {
        _inspectedX = null;
        if (_inspectedK != null && _values.containsKey('k')) {
          _inspectedK = _values['k']?.round();
        }
      }
    });
  }

  void _handlePlotTouch(
    Offset localPosition,
    PlotViewport vp,
    St1PlotSpec plot,
  ) {
    switch (plot) {
      case St1CurvePlotSpec():
        final rawX = vp.toData(localPosition).dx;
        final x = clampDouble(rawX, plot.xMin, plot.xMax);
        setState(() {
          _inspectedX = x;
        });
      case St1BarPlotSpec():
        if (plot.bars.isEmpty) return;
        final rawX = vp.toData(localPosition).dx;
        final k = rawX.round().clamp(0, plot.bars.length - 1);
        setState(() {
          _values = _config.normalize({..._values, 'k': k.toDouble()}, 'k');
          _inspectedK = k;
        });
    }
  }

  PlotViewport _buildViewport(Size size, St1PlotSpec plot) {
    switch (plot) {
      case St1CurvePlotSpec():
        final yMax = math.max(1e-6, plot.yPeak * 1.15);
        return PlotViewport(
          size,
          xMin: plot.xMin,
          xMax: plot.xMax,
          yMin: 0.0,
          yMax: yMax,
          padding: const EdgeInsets.fromLTRB(46, 22, 14, 34),
        );
      case St1BarPlotSpec():
        final count = math.max(1, plot.bars.length);
        var peak = 0.0;
        for (final b in plot.bars) {
          if (b.y > peak) peak = b.y;
        }
        final yMax = math.max(1e-6, (peak > 0 ? peak : 1.0) * 1.15);
        return PlotViewport(
          size,
          xMin: -0.5,
          xMax: count - 0.5,
          yMin: 0.0,
          yMax: yMax,
          padding: const EdgeInsets.fromLTRB(46, 22, 14, 34),
        );
    }
  }

  String _inspectionText(St1PlotSpec plot) {
    switch (plot) {
      case St1CurvePlotSpec():
        final ix = _inspectedX;
        if (ix == null) {
          return 'Tap or drag across the curve to inspect f(x) and F(x).';
        }
        final fx = plot.density(ix);
        final cdf = switch (_distId) {
          DistributionId.normal => normalCdf(
              ix,
              _values['mu'] ?? 0.0,
              clampDouble(_values['sigma'] ?? 1.0, 0.2, 3.0),
            ),
          DistributionId.exponential => exponentialCdf(
              ix,
              clampDouble(_values['lambda'] ?? 0.5, 0.1, 3.0),
            ),
          _ => 0.0,
        };
        return 'x = ${formatFixed(ix, 2)},  f(x) = ${formatFixed(fx, 4)},  F(x) = ${formatFixed(cdf, 4)}';
      case St1BarPlotSpec():
        final ik = _inspectedK;
        if (ik == null) {
          return 'Tap any bar to select k and inspect P(X = k).';
        }
        final bar = plot.bars.firstWhere(
          (b) => b.x == ik,
          orElse: () => (x: ik, y: 0.0),
        );
        return 'k = ${bar.x},  P(X = ${bar.x}) = ${formatProbability(bar.y)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    final built = config.build(_values);
    final plot = built.plot;
    final isCurve = plot is St1CurvePlotSpec;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Distribution Selector Card
        _SectionCard(
          title: 'Distribution',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentPicker<DistributionId>(
                value: _distId,
                items: [
                  for (final id in distributionOrder)
                    (id, st1Distributions[id]!.optionLabel, null),
                ],
                onChanged: _selectDistribution,
              ),
              const SizedBox(height: 10),
              Text(
                config.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                config.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Plot Card
        SimPlotCard(
          title: config.name,
          subtitle: '${built.summaryLabel} = ${formatFixed(built.result, 4)}',
          badge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.maroon.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              isCurve ? 'PDF' : 'PMF',
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.maroon,
              ),
            ),
          ),
          legend: SimLegend(
            items: isCurve
                ? [
                    const SimLegendItem('Density f(x)', AppColors.maroon),
                    SimLegendItem(
                      'Shaded P',
                      AppColors.maroon.withValues(alpha: 0.34),
                    ),
                    const SimLegendItem(
                      'Mean',
                      AppColors.maroon,
                      dashed: true,
                    ),
                  ]
                : const [
                    SimLegendItem('PMF P(X = k)', Color(0xFFE4D6BE)),
                    SimLegendItem('Selected k', AppColors.maroon),
                    SimLegendItem('Mean', AppColors.maroon, dashed: true),
                  ],
          ),
          footer: _InspectionReadout(
            text: _inspectionText(plot),
            active: isCurve ? _inspectedX != null : _inspectedK != null,
          ),
          child: AspectRatio(
            aspectRatio: 1.45,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                final vp = _buildViewport(size, plot);
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) =>
                        _handlePlotTouch(d.localPosition, vp, plot),
                    onHorizontalDragUpdate: (d) =>
                        _handlePlotTouch(d.localPosition, vp, plot),
                    child: CustomPaint(
                      size: size,
                      painter: _St1PlotPainter(
                        vp: vp,
                        spec: plot,
                        inspectedX: _inspectedX,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Summary Metric Strip
        SimMetricWrap(
          maxColumns: 4,
          metrics: [
            SimMetricWrapItem(
              'Probability',
              formatFixed(built.result, 4),
            ),
            SimMetricWrapItem(
              'Percent',
              '${formatFixed(built.result * 100, 2)}%',
            ),
            SimMetricWrapItem(
              'Mean',
              formatNumber(built.mean),
              color: AppColors.ink,
            ),
            SimMetricWrapItem(
              'Variance',
              formatNumber(built.variance),
              color: AppColors.ink,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4. Parameters Card
        _SectionCard(
          title: 'Parameters',
          trailing: TextButton.icon(
            onPressed: _resetDefaults,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: AppColors.maroon,
            ),
            icon: const Icon(Icons.restart_alt_rounded, size: 17),
            label: const Text(
              'Reset defaults',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < config.sliders.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _St1SliderRow(
                  def: config.sliders[i],
                  values: _values,
                  onChanged: _onSliderChanged,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 5. Calculation Card
        _SectionCard(
          title: 'Calculation',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < built.rows.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _CalculationRowView(row: built.rows[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _St1SliderRow extends StatelessWidget {
  final SliderDef def;
  final Map<String, double> values;
  final void Function(String key, double value) onChanged;

  const _St1SliderRow({
    required this.def,
    required this.values,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final min = def.min(values);
    final rawMax = def.max(values);
    final max = rawMax > min ? rawMax : min + def.step;
    final rawVal = values[def.key] ?? min;
    final value = rawVal.clamp(min, max).toDouble();
    final decimals = decimalsOf(def.step);
    final divisions = math.max(1, ((max - min) / def.step).round());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                def.label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.blush,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                formatFixed(value, decimals),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.maroon,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
          ),
          child: Slider(
            min: min,
            max: max,
            divisions: divisions,
            value: value,
            onChanged: (v) {
              final next = roundTo(clampDouble(v, min, max), decimals);
              onChanged(def.key, next);
            },
          ),
        ),
        Text(
          def.hint,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.muted,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _CalculationRowView extends StatelessWidget {
  final St1TableRow row;

  const _CalculationRowView({required this.row});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: row.highlight ? AppColors.blush : AppColors.cream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: row.highlight
              ? AppColors.maroon.withValues(alpha: 0.28)
              : AppColors.line,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              row.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: row.highlight ? FontWeight.w800 : FontWeight.w600,
                color: row.highlight ? AppColors.maroon : AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              row.value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: row.highlight ? FontWeight.w800 : FontWeight.w600,
                color: row.highlight ? AppColors.maroon : AppColors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectionReadout extends StatelessWidget {
  final String text;
  final bool active;

  const _InspectionReadout({required this.text, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.tipBg : AppColors.cream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? AppColors.tip.withValues(alpha: 0.25)
              : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          Icon(
            active ? Icons.my_location_rounded : Icons.touch_app_rounded,
            size: 16,
            color: active ? AppColors.tip : AppColors.muted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? const Color(0xFF174EA6) : AppColors.muted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _St1PlotPainter extends CustomPainter {
  final PlotViewport vp;
  final St1PlotSpec spec;
  final double? inspectedX;

  const _St1PlotPainter({
    required this.vp,
    required this.spec,
    required this.inspectedX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const style = SimPlotStyle.light();
    final s = spec;
    switch (s) {
      case St1CurvePlotSpec():
        _paintCurve(canvas, s, style);
      case St1BarPlotSpec():
        _paintBars(canvas, s, style);
    }
  }

  void _paintCurve(
    Canvas canvas,
    St1CurvePlotSpec curve,
    SimPlotStyle style,
  ) {
    paintAxesAndGrid(
      canvas,
      vp,
      style,
      xLabel: curve.xLabel,
      yLabel: curve.yLabel,
      drawZeroAxes: true,
      xTickFormat: (v) => formatNumber(v, 2),
      yTickFormat: (v) => formatNumber(v, 2),
    );

    final rect = vp.plotRect;
    canvas.save();
    canvas.clipRect(rect);

    final from = clampDouble(
      math.min(curve.shadeFrom, curve.shadeTo),
      curve.xMin,
      curve.xMax,
    );
    final to = clampDouble(
      math.max(curve.shadeFrom, curve.shadeTo),
      curve.xMin,
      curve.xMax,
    );
    final basePy = vp.sy(0.0);

    if (to > from) {
      final n = math.max(
        2,
        (((to - from) / (curve.xMax - curve.xMin)) * rect.width * 2).ceil(),
      );
      final shadePath = Path()..moveTo(vp.sx(from), basePy);
      for (var i = 0; i <= n; i++) {
        final x = from + (to - from) * i / n;
        shadePath.lineTo(vp.sx(x), vp.sy(curve.density(x)));
      }
      shadePath
        ..lineTo(vp.sx(to), basePy)
        ..close();

      canvas.drawPath(
        shadePath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.maroon.withValues(alpha: 0.34),
              AppColors.maroon.withValues(alpha: 0.08),
            ],
          ).createShader(rect),
      );

      final edgePaint = Paint()
        ..color = AppColors.maroon
        ..strokeWidth = 1.2;
      for (final edge in [from, to]) {
        final ex = vp.sx(edge);
        canvas.drawLine(
          Offset(ex, basePy),
          Offset(ex, vp.sy(curve.density(edge))),
          edgePaint,
        );
      }
    }

    // Smooth curve
    final samples = math.max(200, (rect.width * 2).ceil());
    final curvePath = Path();
    for (var i = 0; i <= samples; i++) {
      final x = curve.xMin + (curve.xMax - curve.xMin) * i / samples;
      final px = vp.sx(x);
      final py = vp.sy(curve.density(x));
      i == 0 ? curvePath.moveTo(px, py) : curvePath.lineTo(px, py);
    }
    canvas.drawPath(
      curvePath,
      Paint()
        ..color = AppColors.maroon
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    if (curve.mean >= curve.xMin && curve.mean <= curve.xMax) {
      _paintMeanLine(canvas, curve.mean);
    }

    if (inspectedX != null) {
      final ix = clampDouble(inspectedX!, curve.xMin, curve.xMax);
      final iy = curve.density(ix);
      final px = vp.sx(ix);
      final py = vp.sy(iy);
      canvas.drawLine(
        Offset(px, rect.top),
        Offset(px, rect.bottom),
        Paint()
          ..color = AppColors.tip.withValues(alpha: 0.75)
          ..strokeWidth = 1.3,
      );
      canvas.drawCircle(
        Offset(px, py),
        4.5,
        Paint()..color = AppColors.tip,
      );
      canvas.drawCircle(
        Offset(px, py),
        4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    canvas.restore();
  }

  void _paintBars(
    Canvas canvas,
    St1BarPlotSpec barSpec,
    SimPlotStyle style,
  ) {
    final rect = vp.plotRect;
    final count = barSpec.bars.length;
    final maxLabels = math.max(2, (rect.width / 34).floor());
    final rawStep = math.max(1, (count / maxLabels).ceil());
    final niceStep = rawStep <= 1
        ? 1
        : rawStep <= 2
            ? 2
            : rawStep <= 5
                ? 5
                : rawStep <= 10
                    ? 10
                    : ((rawStep / 10).ceil() * 10);
    final xTicks = <double>[
      for (var x = 0; x < count; x += niceStep) x.toDouble(),
    ];

    paintAxesAndGrid(
      canvas,
      vp,
      style,
      xTicks: xTicks,
      xLabel: barSpec.xLabel,
      yLabel: barSpec.yLabel,
      drawZeroAxes: false,
      xTickFormat: (v) => '${v.round()}',
      yTickFormat: (v) => formatNumber(v, 2),
    );

    canvas.save();
    canvas.clipRect(rect);

    final slotPx = rect.width / math.max(1, count);
    final barW = math.max(1.5, slotPx * 0.72);
    final basePy = vp.sy(0.0);

    for (final b in barSpec.bars) {
      final cx = vp.sx(b.x.toDouble());
      final topPy = vp.sy(b.y);
      final selected = b.x == barSpec.highlight;
      final r = Rect.fromLTRB(
        cx - barW / 2,
        math.min(topPy, basePy),
        cx + barW / 2,
        basePy,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()
          ..color = selected ? AppColors.maroon : const Color(0xFFE4D6BE),
      );
    }

    if (barSpec.mean >= vp.xMin && barSpec.mean <= vp.xMax) {
      _paintMeanLine(canvas, barSpec.mean);
    }

    canvas.restore();
  }

  void _paintMeanLine(Canvas canvas, double mean) {
    final rect = vp.plotRect;
    final mx = vp.sx(mean);
    paintDashedLine(
      canvas,
      Offset(mx, rect.bottom),
      Offset(mx, rect.top),
      Paint()
        ..color = AppColors.maroon
        ..strokeWidth = 1.4,
    );
    final nearRight = mx > rect.right - 46;
    paintLabel(
      canvas,
      'mean',
      Offset(
        nearRight
            ? math.max(rect.left + 4, mx - 40)
            : math.min(mx + 4, math.max(rect.left + 4, rect.right - 38)),
        rect.top + 4,
      ),
      color: AppColors.maroon,
      size: 11,
      weight: FontWeight.w700,
      bg: Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_St1PlotPainter oldDelegate) => true;
}
