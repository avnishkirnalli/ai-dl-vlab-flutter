import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'st_5_math.dart';

const Color _priorColor = Color(0xFF2563EB);
const Color _likelihoodColor = Color(0xFFD97706);
const Color _posteriorColor = Color(0xFF800000);

/// Interactive Conjugate Beta-Binomial Bayesian Inference simulation for ST-5.
class St5Simulation extends StatefulWidget {
  const St5Simulation({super.key});

  @override
  State<St5Simulation> createState() => _St5SimulationState();
}

class _St5SimulationState extends State<St5Simulation> {
  double _alpha = 1.0;
  double _beta = 1.0;
  int _heads = 7;
  int _tails = 3;

  void _reset() {
    setState(() {
      _alpha = 1.0;
      _beta = 1.0;
      _heads = 7;
      _tails = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = st5PosteriorSummary(_alpha, _beta, _heads, _tails);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPriorCard(),
        const SizedBox(height: 12),
        _buildDataCard(),
        const SizedBox(height: 12),
        _buildPlotCard(summary),
        const SizedBox(height: 12),
        _buildSummaryCard(summary),
      ],
    );
  }

  Widget _buildPriorCard() {
    return _SectionCard(
      title: 'Prior belief · Beta(α, β)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in st5Presets)
                ChoiceChip(
                  selected: _alpha == preset.alpha && _beta == preset.beta,
                  showCheckmark: false,
                  label: Text(preset.name),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _alpha == preset.alpha && _beta == preset.beta
                        ? AppColors.maroon
                        : AppColors.ink,
                  ),
                  selectedColor: AppColors.blush,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: _alpha == preset.alpha && _beta == preset.beta
                        ? AppColors.maroon
                        : AppColors.line,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _alpha = preset.alpha;
                      _beta = preset.beta;
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 10),
          SimSlider(
            label: 'Prior α',
            value: _alpha,
            min: 0.5,
            max: 30,
            divisions: 59,
            format: st5FormatCount,
            onChanged: (v) => setState(() => _alpha = v),
          ),
          SimSlider(
            label: 'Prior β',
            value: _beta,
            min: 0.5,
            max: 30,
            divisions: 59,
            format: st5FormatCount,
            onChanged: (v) => setState(() => _beta = v),
          ),
        ],
      ),
    );
  }

  Widget _buildDataCard() {
    return _SectionCard(
      title: 'Observed coin flips',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SimSlider(
            label: 'Heads (k)',
            value: _heads.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _heads = v.round()),
          ),
          SimSlider(
            label: 'Tails (n−k)',
            value: _tails.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _tails = v.round()),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () =>
                    setState(() => _heads = st5IncrementCount(_heads)),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('+1 Head', style: TextStyle(fontSize: 13.5)),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _tails = st5IncrementCount(_tails)),
                style: _outlineStyle(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('+1 Tail', style: TextStyle(fontSize: 13.5)),
              ),
              OutlinedButton.icon(
                onPressed: _reset,
                style: _outlineStyle(),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset', style: TextStyle(fontSize: 13.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlotCard(St5PosteriorSummary summary) {
    return _SectionCard(
      title: 'Prior, likelihood & posterior',
      headerTrailing: Text(
        'Beta(${st5FormatCount(summary.posteriorAlpha)}, ${st5FormatCount(summary.posteriorBeta)})',
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: AppColors.maroon,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 215,
            child: CustomPaint(
              painter: _BetaDensityPainter(summary: summary),
            ),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendItem(color: _priorColor, label: 'Prior', dashed: true),
              _LegendItem(
                color: _likelihoodColor,
                label: 'Likelihood (scaled)',
                dashed: true,
              ),
              _LegendItem(color: _posteriorColor, label: 'Posterior'),
              _LegendItem(
                color: Color(0x44800000),
                label: '95% Credible interval',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(St5PosteriorSummary summary) {
    final priorPct = (summary.priorShare * 100).round();
    final dataPct = 100 - priorPct;
    return _SectionCard(
      title: 'Posterior summary',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _CompactMetric('Post. mean', summary.mean.toStringAsFixed(3)),
              const SizedBox(width: 8),
              _CompactMetric('Flips (n)', '${summary.n}'),
              const SizedBox(width: 8),
              _CompactMetric('Prior share', '$priorPct%'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(
              '95% credible interval: [${summary.lower.toStringAsFixed(3)}, ${summary.upper.toStringAsFixed(3)}]',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.maroon,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Influence: Prior vs Observed Data',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (priorPct > 0)
                    Expanded(
                      flex: priorPct,
                      child: Container(color: _priorColor),
                    ),
                  if (dataPct > 0)
                    Expanded(
                      flex: dataPct,
                      child: Container(color: _posteriorColor),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Prior: $priorPct% (${st5FormatCount(summary.totalStrength)})',
                  style: const TextStyle(fontSize: 11.5, color: _priorColor, fontWeight: FontWeight.w700),
                ),
              ),
              Expanded(
                child: Text(
                  'Data: $dataPct% (${summary.n})',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 11.5, color: _posteriorColor, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ButtonStyle _outlineStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 42),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    side: const BorderSide(color: AppColors.line, width: 1.2),
    foregroundColor: AppColors.ink,
    backgroundColor: Colors.white,
  );
}

class _BetaDensityPainter extends CustomPainter {
  final St5PosteriorSummary summary;
  const _BetaDensityPainter({required this.summary});

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 36.0;
    const padRight = 14.0;
    const padTop = 16.0;
    const padBottom = 30.0;
    final plotW = size.width - padLeft - padRight;
    final plotH = size.height - padTop - padBottom;
    if (plotW <= 0 || plotH <= 0) return;

    const steps = 160;
    final ps = [for (var i = 0; i <= steps; i++) i / steps];
    final priorYs = [
      for (final p in ps)
        _cap(st5BetaPdf(p, summary.alpha, summary.beta)),
    ];
    final postYs = [
      for (final p in ps)
        _cap(st5BetaPdf(p, summary.posteriorAlpha, summary.posteriorBeta)),
    ];
    final rawLik = summary.n > 0
        ? [
            for (final p in ps)
              _cap(
                st5BetaPdf(
                  p,
                  summary.heads + 1.0,
                  summary.tails + 1.0,
                ),
              ),
          ]
        : null;

    var yMax = 1.2;
    for (final y in priorYs) {
      if (y.isFinite && y > yMax) yMax = y;
    }
    for (final y in postYs) {
      if (y.isFinite && y > yMax) yMax = y;
    }
    if (rawLik != null) {
      for (final y in rawLik) {
        if (y.isFinite && y > yMax) yMax = y;
      }
    }
    yMax = math.min(yMax * 1.1, 25.0);

    double px(double p) => padLeft + p * plotW;
    double py(double y) => (size.height - padBottom) - (y.clamp(0.0, yMax) / yMax) * plotH;

    final grid = Paint()
      ..color = const Color(0xFFE7E5E4)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final p = i * 0.25;
      final x = px(p);
      canvas.drawLine(Offset(x, padTop), Offset(x, size.height - padBottom), grid);
      _drawText(
        canvas,
        p == 0 || p == 1 ? '${p.toInt()}' : p.toStringAsFixed(2),
        Offset(x, size.height - padBottom + 11),
        center: true,
        color: const Color(0xFF64748B),
        fontSize: 9.5,
      );
    }

    for (var i = 0; i <= 3; i++) {
      final yVal = yMax * i / 3;
      final y = py(yVal);
      canvas.drawLine(Offset(padLeft, y), Offset(size.width - padRight, y), grid);
      _drawText(
        canvas,
        yVal.toStringAsFixed(1),
        Offset(padLeft - 6, y),
        alignRight: true,
        color: const Color(0xFF64748B),
        fontSize: 9.5,
      );
    }

    _drawText(
      canvas,
      'Coin bias θ = P(Heads)',
      Offset(padLeft + plotW / 2, size.height - 6),
      center: true,
      color: const Color(0xFF64748B),
      fontSize: 10,
      weight: FontWeight.w600,
    );

    // Shaded 95% credible interval under posterior
    final ciPath = Path();
    var started = false;
    for (var i = 0; i <= steps; i++) {
      final p = ps[i];
      if (p < summary.lower || p > summary.upper) continue;
      final x = px(p);
      final y = py(postYs[i]);
      if (!started) {
        ciPath.moveTo(x, py(0));
        ciPath.lineTo(x, y);
        started = true;
      } else {
        ciPath.lineTo(x, y);
      }
    }
    if (started) {
      ciPath.lineTo(px(summary.upper), py(0));
      ciPath.close();
      canvas.drawPath(ciPath, Paint()..color = _posteriorColor.withValues(alpha: 0.16));
    }

    // Prior (dashed blue)
    _drawCurve(canvas, ps, priorYs, px, py, _priorColor, dashed: true);
    // Likelihood (dashed amber)
    if (rawLik != null) {
      _drawCurve(canvas, ps, rawLik, px, py, _likelihoodColor, dashed: true);
    }
    // Posterior (solid maroon)
    _drawCurve(canvas, ps, postYs, px, py, _posteriorColor, dashed: false, width: 2.6);

    // Posterior mean marker
    final mx = px(summary.mean);
    canvas.drawLine(
      Offset(mx, padTop),
      Offset(mx, size.height - padBottom),
      Paint()
        ..color = _posteriorColor
        ..strokeWidth = 1.6,
    );
  }

  double _cap(double y) => y.isFinite ? math.min(y, 25.0) : 25.0;

  void _drawCurve(
    Canvas canvas,
    List<double> xs,
    List<double> ys,
    double Function(double) px,
    double Function(double) py,
    Color color, {
    required bool dashed,
    double width = 2.0,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    if (!dashed) {
      final path = Path();
      for (var i = 0; i < xs.length; i++) {
        final pt = Offset(px(xs[i]), py(ys[i]));
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(path, paint);
      return;
    }

    for (var i = 1; i < xs.length; i += 2) {
      canvas.drawLine(
        Offset(px(xs[i - 1]), py(ys[i - 1])),
        Offset(px(xs[i]), py(ys[i])),
        paint,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool center = false,
    bool alignRight = false,
    required Color color,
    required double fontSize,
    FontWeight weight = FontWeight.w500,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = center
        ? anchor - Offset(tp.width / 2, tp.height / 2)
        : alignRight
        ? anchor - Offset(tp.width, tp.height / 2)
        : anchor - Offset(0, tp.height / 2);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_BetaDensityPainter old) =>
      old.summary.alpha != summary.alpha ||
      old.summary.beta != summary.beta ||
      old.summary.heads != summary.heads ||
      old.summary.tails != summary.tails;
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? headerTrailing;
  final Widget child;
  const _SectionCard({
    required this.title,
    this.headerTrailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  ?headerTrailing,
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

class _CompactMetric extends StatelessWidget {
  final String label;
  final String value;
  const _CompactMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7F2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.maroon,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;
  const _LegendItem({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 14,
          height: 10,
          child: dashed
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(width: 5, height: 2.5, color: color),
                    Container(width: 5, height: 2.5, color: color),
                  ],
                )
              : Center(child: Container(width: 14, height: 6, color: color)),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
