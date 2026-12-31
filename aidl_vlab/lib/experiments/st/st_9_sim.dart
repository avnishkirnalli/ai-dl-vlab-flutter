import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/sim_kit.dart';
import 'st_9_math.dart';

/// Interactive Flutter simulation for ST-9: Linear and Multiple Linear Regression.
class St9Simulation extends StatefulWidget {
  const St9Simulation({super.key});

  @override
  State<St9Simulation> createState() => _St9SimulationState();
}

class _St9SimulationState extends State<St9Simulation> {
  St9Mode _mode = St9Mode.simple;
  St9Preset _preset = St9Preset.linear;
  List<St9Point> _points = List.of(St9Preset.linear.points);
  bool _useManualLine = false;
  double _manualB0 = 1.0;
  double _manualB1 = 1.8;

  // Multiple regression controls: y = 2 + 1.5*x1 + trueB2*x2 + noise
  double _trueB2 = 2.0;
  double _noiseStd = 0.6;
  double _collinearity = 0.1;

  void _selectPreset(St9Preset preset) {
    setState(() {
      _preset = preset;
      _points = List.of(preset.points);
      if (_useManualLine) {
        final ols = computeSimpleRegression(_points);
        _manualB0 = double.parse(ols.olsB0.clamp(-5.0, 8.0).toStringAsFixed(2));
        _manualB1 = double.parse(ols.olsB1.clamp(-1.0, 3.5).toStringAsFixed(2));
      }
    });
  }

  void _addPointFromTap(Offset localPos, Size size) {
    const leftPad = 36.0;
    const rightPad = 16.0;
    const topPad = 16.0;
    const bottomPad = 26.0;
    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;
    if (plotW <= 0 || plotH <= 0) return;

    final rawX = ((localPos.dx - leftPad) / plotW) * 10.0;
    final rawY = ((topPad + plotH - localPos.dy) / plotH) * 18.0;
    final x = double.parse(rawX.clamp(0.5, 9.5).toStringAsFixed(2));
    final y = double.parse(rawY.clamp(0.5, 17.5).toStringAsFixed(2));
    setState(() {
      _points = [..._points, St9Point(x, y)];
    });
  }

  @override
  Widget build(BuildContext context) {
    final simpleStats = computeSimpleRegression(
      _points,
      useManualLine: _useManualLine,
      manualB0: _manualB0,
      manualB1: _manualB1,
    );
    final multiStats = computeMultipleRegression(
      trueB2: _trueB2,
      noiseStd: _noiseStd,
      collinearity: _collinearity,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ST-9 · OLS Regression & Diagnostics',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Fit OLS lines by tapping to add points, compare manual slope/intercept against exact OLS, or explore multiple regression with collinearity (VIF).',
                style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ModeChip(
                    label: 'Simple (1 Predictor)',
                    selected: _mode == St9Mode.simple,
                    onTap: () => setState(() => _mode = St9Mode.simple),
                  ),
                  _ModeChip(
                    label: 'Multiple (2 Predictors)',
                    selected: _mode == St9Mode.multiple,
                    onTap: () => setState(() => _mode = St9Mode.multiple),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_mode == St9Mode.simple)
          ..._buildSimpleMode(simpleStats)
        else
          ..._buildMultipleMode(multiStats),
      ],
    );
  }

  List<Widget> _buildSimpleMode(St9SimpleStats stats) {
    return [
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'DATASET PRESET',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in St9Preset.values)
                  _ModeChip(
                    label: p.shortLabel,
                    selected: _preset == p && _points.length == p.points.length,
                    onTap: () => _selectPreset(p),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _selectPreset(_preset),
                  icon: const Icon(Icons.refresh_rounded, size: 15),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Checkbox(
                  value: _useManualLine,
                  activeColor: AppColors.maroon,
                  visualDensity: VisualDensity.compact,
                  onChanged: (v) {
                    final checked = v ?? false;
                    setState(() {
                      _manualB0 = double.parse(
                        stats.olsB0.clamp(-5.0, 8.0).toStringAsFixed(2),
                      );
                      _manualB1 = double.parse(
                        stats.olsB1.clamp(-1.0, 3.5).toStringAsFixed(2),
                      );
                      _useManualLine = checked;
                    });
                  },
                ),
                const Flexible(
                  child: Text(
                    'Manual slope / intercept mode',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            if (_useManualLine) ...[
              const SizedBox(height: 6),
              SimSlider(
                label: 'Intercept (β₀)',
                value: _manualB0,
                min: -5.0,
                max: 8.0,
                divisions: 130,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _manualB0 = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Slope (β₁)',
                value: _manualB1,
                min: -1.0,
                max: 3.5,
                divisions: 90,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _manualB1 = v),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SCATTER PLOT & FITTED LINE (TAP TO ADD POINT)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 16 / 10,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  return GestureDetector(
                    onTapDown: (d) => _addPointFromTap(d.localPosition, size),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: CustomPaint(
                        painter: _SimpleScatterPainter(stats: stats),
                        size: size,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _useManualLine
                  ? 'Exact OLS: ŷ = ${stats.olsB0.toStringAsFixed(2)} + ${stats.olsB1.toStringAsFixed(2)}x  ·  Points: ${stats.n}'
                  : 'Centroid (x̄, ȳ) = (${stats.meanX.toStringAsFixed(2)}, ${stats.meanY.toStringAsFixed(2)})  ·  Points: ${stats.n}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RESIDUALS VS FITTED (eᵢ = yᵢ − ŷᵢ)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: CustomPaint(
                  painter: _ResidualPlotPainter(residuals: stats.residuals),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _MetricGrid(
        items: [
          _MetricItem(
            label: 'Fitted Equation',
            value: 'ŷ = ${stats.b0.toStringAsFixed(2)} + ${stats.b1.toStringAsFixed(2)}x',
            color: AppColors.maroon,
          ),
          _MetricItem(
            label: 'R²',
            value: stats.r2.toStringAsFixed(3),
            color: const Color(0xFF1D4E89),
          ),
          _MetricItem(
            label: 'SSE',
            value: stats.sse.toStringAsFixed(2),
            color: AppColors.ink,
          ),
          _MetricItem(
            label: 'RMSE',
            value: stats.rmse.toStringAsFixed(3),
            color: AppColors.ink,
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildMultipleMode(St9MultiStats stats) {
    final highVif = stats.vif > 5.0;
    return [
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SimSlider(
              label: 'True β₂ (x₂ effect)',
              value: _trueB2,
              min: -2.0,
              max: 4.0,
              divisions: 12,
              format: (v) => v.toStringAsFixed(1),
              onChanged: (v) => setState(() => _trueB2 = v),
            ),
            const SizedBox(height: 10),
            SimSlider(
              label: 'Noise σ',
              value: _noiseStd,
              min: 0.0,
              max: 2.5,
              divisions: 25,
              format: (v) => v.toStringAsFixed(2),
              onChanged: (v) => setState(() => _noiseStd = v),
            ),
            const SizedBox(height: 10),
            SimSlider(
              label: 'Collinearity ρ(x₁, x₂)',
              value: _collinearity,
              min: 0.0,
              max: 0.95,
              divisions: 19,
              format: (v) => v.toStringAsFixed(2),
              onChanged: (v) => setState(() => _collinearity = v),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEADBD4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'OLS Normal Equation Fit: β̂ = (XᵀX)⁻¹Xᵀy',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'ŷ = ${stats.b0.toStringAsFixed(2)} + ${stats.b1.toStringAsFixed(2)}·x₁ + ${stats.b2.toStringAsFixed(2)}·x₂',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RESIDUALS VS FITTED (MULTIPLE OLS, n = 24)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: CustomPaint(
                  painter: _ResidualPlotPainter(residuals: stats.residuals),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _MetricGrid(
        items: [
          _MetricItem(
            label: 'R²',
            value: stats.r2.toStringAsFixed(4),
            color: const Color(0xFF1D4E89),
          ),
          _MetricItem(
            label: 'Adjusted R²',
            value: stats.adjR2.toStringAsFixed(4),
            color: AppColors.ink,
          ),
          _MetricItem(
            label: 'RMSE',
            value: stats.rmse.toStringAsFixed(3),
            color: AppColors.ink,
          ),
          _MetricItem(
            label: 'VIF (Collinearity)',
            value: stats.vif.toStringAsFixed(2),
            color: highVif ? const Color(0xFFBE123C) : const Color(0xFF047857),
          ),
        ],
      ),
      if (highVif) ...[
        const SizedBox(height: 10),
        const HintBanner(
          text:
              'High multicollinearity detected (VIF > 5). Individual coefficient estimates β̂₁ and β̂₂ become sensitive to small noise changes.',
        ),
      ],
    ];
  }
}

class _SimpleScatterPainter extends CustomPainter {
  const _SimpleScatterPainter({required this.stats});
  final St9SimpleStats stats;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 36.0;
    const rightPad = 16.0;
    const topPad = 16.0;
    const bottomPad = 26.0;
    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;

    double sx(double x) => leftPad + (x / 10.0) * plotW;
    double sy(double y) => topPad + plotH - (y / 18.0) * plotH;

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (var x = 2; x <= 10; x += 2) {
      canvas.drawLine(Offset(sx(x.toDouble()), topPad), Offset(sx(x.toDouble()), topPad + plotH), gridPaint);
    }
    for (var y = 0; y <= 18; y += 6) {
      canvas.drawLine(Offset(leftPad, sy(y.toDouble())), Offset(leftPad + plotW, sy(y.toDouble())), gridPaint);
    }

    final axisPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(leftPad, topPad + plotH), Offset(leftPad + plotW, topPad + plotH), axisPaint);
    canvas.drawLine(Offset(leftPad, topPad), Offset(leftPad, topPad + plotH), axisPaint);

    // Regression line clipped to plot bounds.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(leftPad, topPad, plotW, plotH));
    final linePaint = Paint()
      ..color = const Color(0xFF1D4E89)
      ..strokeWidth = 2.4;
    canvas.drawLine(
      Offset(sx(0), sy(stats.b0)),
      Offset(sx(10), sy(stats.b0 + 10 * stats.b1)),
      linePaint,
    );

    // Residual vertical segments and data points.
    final resPaint = Paint()
      ..color = AppColors.maroon.withValues(alpha: 0.65)
      ..strokeWidth = 1.4;
    final dotPaint = Paint()..color = AppColors.maroon;
    for (final r in stats.residuals) {
      _drawDashedVertical(canvas, sx(r.x), sy(r.y), sy(r.yhat), resPaint);
      canvas.drawCircle(Offset(sx(r.x), sy(r.y)), 4.5, dotPaint);
    }
    canvas.restore();

    _drawLabel(canvas, '0', Offset(leftPad - 10, topPad + plotH + 4));
    _drawLabel(canvas, '10', Offset(leftPad + plotW - 14, topPad + plotH + 4));
    _drawLabel(canvas, '18', Offset(leftPad - 20, topPad - 2));
    _drawLabel(canvas, '9', Offset(leftPad - 14, sy(9) - 6));
  }

  void _drawDashedVertical(Canvas canvas, double x, double y1, double y2, Paint paint) {
    final start = math.min(y1, y2);
    final end = math.max(y1, y2);
    var y = start;
    while (y < end) {
      canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 4, end)), paint);
      y += 7;
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 10, color: AppColors.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _SimpleScatterPainter oldDelegate) =>
      oldDelegate.stats != stats;
}

class _ResidualPlotPainter extends CustomPainter {
  const _ResidualPlotPainter({required this.residuals});
  final List<St9Residual> residuals;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 36.0;
    const rightPad = 16.0;
    const topPad = 16.0;
    const bottomPad = 24.0;
    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;
    final midY = topPad + plotH / 2;

    final maxYhat = residuals.isEmpty
        ? 18.0
        : math.max(18.0, residuals.map((r) => r.yhat).reduce(math.max));
    final maxAbsE = residuals.isEmpty
        ? 6.0
        : math.max(6.0, residuals.map((r) => r.e.abs()).reduce(math.max) * 1.15);

    final axisPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(leftPad, topPad), Offset(leftPad, topPad + plotH), axisPaint);

    // Zero residual dashed line.
    final zeroPaint = Paint()
      ..color = const Color(0xFF1D4E89)
      ..strokeWidth = 1.5;
    var x = leftPad;
    while (x < leftPad + plotW) {
      canvas.drawLine(Offset(x, midY), Offset(math.min(x + 5, leftPad + plotW), midY), zeroPaint);
      x += 9;
    }

    final dotPaint = Paint()..color = AppColors.maroon;
    for (final r in residuals) {
      final px = leftPad + (r.yhat.clamp(0.0, maxYhat) / maxYhat) * plotW;
      final py = midY - (r.e.clamp(-maxAbsE, maxAbsE) / maxAbsE) * (plotH / 2 - 4);
      canvas.drawCircle(Offset(px, py), 4.0, dotPaint);
    }

    _drawLabel(canvas, '0', Offset(leftPad - 12, midY - 6));
    _drawLabel(canvas, '+${maxAbsE.toStringAsFixed(0)}', Offset(leftPad - 24, topPad - 2));
    _drawLabel(canvas, '-${maxAbsE.toStringAsFixed(0)}', Offset(leftPad - 24, topPad + plotH - 10));
    _drawLabel(canvas, 'Fitted ŷ', Offset(leftPad + plotW / 2 - 18, topPad + plotH + 4));
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 10, color: AppColors.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _ResidualPlotPainter oldDelegate) =>
      oldDelegate.residuals != residuals;
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.maroon,
      backgroundColor: AppColors.cream,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.ink,
      ),
      side: BorderSide(color: selected ? AppColors.maroon : AppColors.line),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _MetricItem {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});
  final List<_MetricItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colCount = constraints.maxWidth >= 520 ? 4 : 2;
        const gap = 8.0;
        final itemWidth = (constraints.maxWidth - gap * (colCount - 1)) / colCount;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          item.value,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: item.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}
