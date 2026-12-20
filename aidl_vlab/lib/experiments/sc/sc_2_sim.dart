import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'sc_2_math.dart';

const List<Color> _palette = [
  Color(0xFF990000),
  Color(0xFF1C7ED6),
  Color(0xFF0F766E),
  Color(0xFFD9480F),
  Color(0xFF7048E8),
  Color(0xFF2B8A3E),
];

/// Interactive Activation Function Explorer simulation for SC-2.
class Sc2Simulation extends StatefulWidget {
  const Sc2Simulation({super.key});

  @override
  State<Sc2Simulation> createState() => _Sc2SimulationState();
}

class _Sc2SimulationState extends State<Sc2Simulation> {
  Sc2Activation _selected = Sc2Activation.sigmoid;
  double _inputX = 0.0;
  double _xSpan = 5.0;
  bool _showDerivative = false;
  bool _compareMode = false;
  final Set<Sc2Activation> _compared = {
    Sc2Activation.sigmoid,
    Sc2Activation.tanh,
    Sc2Activation.relu,
  };
  final List<double> _logits = [2.0, 1.0, 0.1];

  @override
  Widget build(BuildContext context) {
    final meta = sc2MetaFor(_selected);
    final fx = sc2Activate(_selected, _inputX);
    final dfx = sc2Derivative(_selected, _inputX);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSelectorCard(),
        const SizedBox(height: 12),
        _buildPlotCard(fx, dfx),
        const SizedBox(height: 12),
        _buildControlsCard(),
        const SizedBox(height: 12),
        _buildInfoCard(meta, fx, dfx),
        if (_selected == Sc2Activation.softmax) ...[
          const SizedBox(height: 12),
          _buildSoftmaxCard(),
        ],
      ],
    );
  }

  Widget _buildSelectorCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Text(
                'ACTIVATION FUNCTION',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              _PillBtn(
                label: _compareMode ? 'Compare: On' : 'Compare: Off',
                selected: _compareMode,
                onTap: () => setState(() => _compareMode = !_compareMode),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final act in sc2Activations)
                ChoiceChip(
                  label: Text(act.name),
                  selected: _compareMode
                      ? _compared.contains(act.kind)
                      : _selected == act.kind,
                  onSelected: (_) {
                    setState(() {
                      if (_compareMode) {
                        if (_compared.contains(act.kind) && _compared.length > 1) {
                          _compared.remove(act.kind);
                        } else {
                          _compared.add(act.kind);
                        }
                        _selected = act.kind;
                      } else {
                        _selected = act.kind;
                      }
                    });
                  },
                  selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: (_compareMode
                            ? _compared.contains(act.kind)
                            : _selected == act.kind)
                        ? AppColors.maroon
                        : AppColors.ink,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlotCard(double fx, double dfx) {
    final activeList = _compareMode ? _compared.toList() : [_selected];
    return _CardBox(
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
                _compareMode
                    ? (_showDerivative ? "Derivatives f'(x)" : 'Function Comparison')
                    : (_showDerivative
                        ? "${sc2MetaFor(_selected).name} Derivative f'(x)"
                        : '${sc2MetaFor(_selected).name} Curve f(x)'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                _showDerivative
                    ? "f'(${_inputX.toStringAsFixed(1)}) = ${dfx.toStringAsFixed(3)}"
                    : 'f(${_inputX.toStringAsFixed(1)}) = ${fx.toStringAsFixed(3)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 225,
            child: CustomPaint(
              painter: _ActivationPlotPainter(
                activations: activeList,
                xMin: -_xSpan,
                xMax: _xSpan,
                showDerivative: _showDerivative,
                markerX: _inputX,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (var i = 0; i < activeList.length; i++)
                _LegendItem(
                  color: _palette[activeList[i].index % _palette.length],
                  label: sc2MetaFor(activeList[i]).name,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlsCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SimSlider(
            label: 'Input value (x)',
            value: _inputX.clamp(-_xSpan, _xSpan),
            min: -_xSpan,
            max: _xSpan,
            divisions: (_xSpan * 20).round(),
            format: (v) => v.toStringAsFixed(1),
            onChanged: (v) =>
                setState(() => _inputX = double.parse(v.toStringAsFixed(1))),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PillBtn(
                label: _showDerivative ? "Showing f'(x)" : 'Show f(x)',
                selected: _showDerivative,
                onTap: () => setState(() => _showDerivative = !_showDerivative),
              ),
              for (final span in const [3.0, 5.0, 10.0])
                _PillBtn(
                  label: '±${span.round()}',
                  selected: (_xSpan - span).abs() < 1e-6,
                  onTap: () => setState(() {
                    _xSpan = span;
                    _inputX = _inputX.clamp(-span, span);
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(Sc2ActivationMeta meta, double fx, double dfx) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            meta.name,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.formula,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.maroonDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  meta.derivativeFormula,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            meta.description,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _ValueBadge(label: 'f(x)', value: fx.toStringAsFixed(4)),
              _ValueBadge(label: "f'(x)", value: dfx.toStringAsFixed(4)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSoftmaxCard() {
    final probs = sc2SoftmaxVector(_logits);
    final labels = const ['Class A', 'Class B', 'Class C'];
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Softmax Probability Vector',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Adjust raw logits to see probabilities normalized to sum to 1.00.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < 3; i++) ...[
            SimSlider(
              label: '${labels[i]} logit (z${i + 1})',
              value: _logits[i],
              min: -5,
              max: 5,
              divisions: 100,
              format: (v) => v.toStringAsFixed(1),
              onChanged: (v) =>
                  setState(() => _logits[i] = double.parse(v.toStringAsFixed(1))),
            ),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: probs[i].clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.line,
                      color: _palette[i],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(probs[i] * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  final Widget child;
  const _CardBox({required this.child});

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

class _PillBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PillBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.maroon : const Color(0xFFF3ECEE),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 3, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

class _ValueBadge extends StatelessWidget {
  final String label;
  final String value;
  const _ValueBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        '$label = $value',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _ActivationPlotPainter extends CustomPainter {
  final List<Sc2Activation> activations;
  final double xMin;
  final double xMax;
  final bool showDerivative;
  final double markerX;

  _ActivationPlotPainter({
    required this.activations,
    required this.xMin,
    required this.xMax,
    required this.showDerivative,
    required this.markerX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 36.0;
    const padR = 12.0;
    const padT = 14.0;
    const padB = 24.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);
    const steps = 160;

    double yMin = double.infinity;
    double yMax = double.negativeInfinity;
    final curves = <List<Offset>>[];

    for (final act in activations) {
      final pts = <Offset>[];
      for (var i = 0; i <= steps; i++) {
        final x = xMin + (xMax - xMin) * i / steps;
        final y = showDerivative ? sc2Derivative(act, x) : sc2Activate(act, x);
        if (y < yMin) yMin = y;
        if (y > yMax) yMax = y;
        pts.add(Offset(x, y));
      }
      curves.add(pts);
    }

    if ((yMax - yMin).abs() < 1e-6) {
      yMin -= 0.5;
      yMax += 0.5;
    } else {
      final pad = (yMax - yMin) * 0.12;
      yMin -= pad;
      yMax += pad;
    }

    double sx(double x) => padL + ((x - xMin) / (xMax - xMin)) * w;
    double sy(double y) => padT + h - ((y - yMin) / (yMax - yMin)) * h;

    // Grid & axes
    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final yVal = yMin + (yMax - yMin) * i / 4;
      final py = sy(yVal);
      canvas.drawLine(Offset(padL, py), Offset(padL + w, py), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: yVal.toStringAsFixed(1),
          style: const TextStyle(fontSize: 9, color: AppColors.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padL - tp.width - 4, py - tp.height / 2));
    }

    final axisPaint = Paint()
      ..color = AppColors.muted.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    if (yMin <= 0 && yMax >= 0) {
      canvas.drawLine(Offset(padL, sy(0)), Offset(padL + w, sy(0)), axisPaint);
    }
    if (xMin <= 0 && xMax >= 0) {
      canvas.drawLine(Offset(sx(0), padT), Offset(sx(0), padT + h), axisPaint);
    }

    // Plot each activation curve
    for (var c = 0; c < activations.length; c++) {
      final color = _palette[activations[c].index % _palette.length];
      final path = Path();
      final pts = curves[c];
      for (var i = 0; i < pts.length; i++) {
        final px = sx(pts[i].dx);
        final py = sy(pts[i].dy);
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );

      final my = showDerivative
          ? sc2Derivative(activations[c], markerX)
          : sc2Activate(activations[c], markerX);
      canvas.drawCircle(
        Offset(sx(markerX), sy(my)),
        4.5,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ActivationPlotPainter old) =>
      old.activations != activations ||
      old.xMin != xMin ||
      old.xMax != xMax ||
      old.showDerivative != showDerivative ||
      old.markerX != markerX;
}
