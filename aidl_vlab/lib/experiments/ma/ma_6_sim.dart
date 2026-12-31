import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ma_6_math.dart';

const Color _forwardColor = Color(0xFF1D4E89);
const Color _backwardColor = AppColors.maroon;

/// Interactive Computational Graph & Backpropagation simulation for MA-6.
class Ma6Simulation extends StatefulWidget {
  const Ma6Simulation({super.key});

  @override
  State<Ma6Simulation> createState() => _Ma6SimulationState();
}

class _Ma6SimulationState extends State<Ma6Simulation> {
  double _x = 2.0;
  double _w = 1.5;
  double _b = 0.5;
  double _y = 5.0;
  double _lr = 0.08;
  bool _showBackward = true;
  final List<double> _lossHistory = [];

  void _stepUpdate() {
    final g = ma6Evaluate(x: _x, w: _w, b: _b, y: _y);
    final next = ma6GradientStep(graph: g, learningRate: _lr);
    setState(() {
      if (_lossHistory.length >= 25) _lossHistory.removeAt(0);
      _lossHistory.add(double.parse(g.loss.toStringAsFixed(4)));
      _w = next.w;
      _b = next.b;
      _showBackward = true;
    });
  }

  void _resetAll() {
    setState(() {
      _x = 2.0;
      _w = 1.5;
      _b = 0.5;
      _y = 5.0;
      _lr = 0.08;
      _lossHistory.clear();
      _showBackward = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final graph = ma6Evaluate(x: _x, w: _w, b: _b, y: _y);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeaderCard(),
        const SizedBox(height: 12),
        _buildGraphCard(graph),
        const SizedBox(height: 12),
        _buildControlsCard(),
        if (_showBackward) ...[
          const SizedBox(height: 12),
          _buildChainRuleCard(graph),
        ],
        const SizedBox(height: 12),
        _buildMetricsRow(graph),
        if (_lossHistory.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildLossCard(),
        ],
      ],
    );
  }

  Widget _buildHeaderCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MA-6 · COMPUTATIONAL GRAPH SIMULATOR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Adjust x, w, b, and y to inspect forward values (blue) and backward gradients ∂L/∂· (maroon) across every gate.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('1. Forward Only'),
                selected: !_showBackward,
                onSelected: (_) => setState(() => _showBackward = false),
                selectedColor: _forwardColor.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: !_showBackward ? _forwardColor : AppColors.ink,
                ),
              ),
              ChoiceChip(
                label: const Text('2. Forward + Backward'),
                selected: _showBackward,
                onSelected: (_) => setState(() => _showBackward = true),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _showBackward ? AppColors.maroon : AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGraphCard(Ma6GraphState graph) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Computational Graph',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 580,
              height: 168,
              child: CustomPaint(
                painter: _CompGraphPainter(
                  graph: graph,
                  showBackward: _showBackward,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              const _LegendDot(color: _forwardColor, label: 'Forward values'),
              if (_showBackward)
                const _LegendDot(
                  color: _backwardColor,
                  label: 'Backward gradients ∂L/∂node',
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
          const Text(
            'PARAMETERS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          SimSlider(
            label: 'Input x',
            value: _x.clamp(-3.0, 4.0),
            min: -3.0,
            max: 4.0,
            divisions: 70,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _x = double.parse(v.toStringAsFixed(2))),
          ),
          SimSlider(
            label: 'Weight w',
            value: _w.clamp(-3.0, 4.0),
            min: -3.0,
            max: 4.0,
            divisions: 70,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _w = double.parse(v.toStringAsFixed(2))),
          ),
          SimSlider(
            label: 'Bias b',
            value: _b.clamp(-3.0, 4.0),
            min: -3.0,
            max: 4.0,
            divisions: 70,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _b = double.parse(v.toStringAsFixed(2))),
          ),
          SimSlider(
            label: 'Target y',
            value: _y.clamp(-2.0, 8.0),
            min: -2.0,
            max: 8.0,
            divisions: 20,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _y = double.parse(v.toStringAsFixed(2))),
          ),
          SimSlider(
            label: 'Step η',
            value: _lr.clamp(0.01, 0.2),
            min: 0.01,
            max: 0.2,
            divisions: 19,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _lr = double.parse(v.toStringAsFixed(2))),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _stepUpdate,
                icon: const Icon(Icons.trending_down_rounded, size: 18),
                label: const Text('Apply 1 GD Step'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _resetAll,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChainRuleCard(Ma6GraphState g) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.blush.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.maroon.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CHAIN RULE BREAKDOWN',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '∂L/∂w = (∂L/∂e)(∂e/∂z)(∂z/∂u)(∂u/∂w) = '
            '(${g.dLde.toStringAsFixed(2)})(1)(1)(${g.x.toStringAsFixed(2)}) = ${g.dLdw.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.45,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '∂L/∂b = (∂L/∂z)(∂z/∂b) = (${g.dLdz.toStringAsFixed(2)})(1) = ${g.dLdb.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.45,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsRow(Ma6GraphState g) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _MetricTile(
          label: 'Prediction z',
          value: g.z.toStringAsFixed(3),
          color: _forwardColor,
        ),
        _MetricTile(
          label: 'Loss L = (z−y)²',
          value: g.loss.toStringAsFixed(3),
          color: _backwardColor,
        ),
        _MetricTile(
          label: 'Gradient ∂L/∂w',
          value: g.dLdw.toStringAsFixed(3),
          color: AppColors.ink,
        ),
        _MetricTile(
          label: 'Steps taken',
          value: '${_lossHistory.length}',
          color: AppColors.ink,
        ),
      ],
    );
  }

  Widget _buildLossCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Loss History',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 100,
            child: CustomPaint(painter: _LossPainter(losses: _lossHistory)),
          ),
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

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 120, maxWidth: 220),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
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

void _drawText(
  Canvas canvas,
  String text,
  Offset center,
  Color color, {
  double fontSize = 10.5,
  FontWeight weight = FontWeight.w700,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
}

class _CompGraphPainter extends CustomPainter {
  final Ma6GraphState graph;
  final bool showBackward;

  _CompGraphPainter({required this.graph, required this.showBackward});

  @override
  void paint(Canvas canvas, Size size) {
    final g = graph;
    final nodes = [
      (
        cx: 54.0,
        title: 'w, x',
        sub: '${g.w.toStringAsFixed(2)}×${g.x.toStringAsFixed(2)}',
        fwd: 'w=${g.w.toStringAsFixed(2)}',
        bwd: '∂w=${g.dLdw.toStringAsFixed(2)}',
      ),
      (
        cx: 170.0,
        title: 'u = w·x',
        sub: 'Multiply',
        fwd: 'u=${g.u.toStringAsFixed(2)}',
        bwd: '∂u=${g.dLdu.toStringAsFixed(2)}',
      ),
      (
        cx: 286.0,
        title: 'z = u+b',
        sub: 'b=${g.b.toStringAsFixed(2)}',
        fwd: 'z=${g.z.toStringAsFixed(2)}',
        bwd: '∂z=${g.dLdz.toStringAsFixed(2)}',
      ),
      (
        cx: 402.0,
        title: 'e = z−y',
        sub: 'y=${g.y.toStringAsFixed(2)}',
        fwd: 'e=${g.e.toStringAsFixed(2)}',
        bwd: '∂e=${g.dLde.toStringAsFixed(2)}',
      ),
      (
        cx: 518.0,
        title: 'L = e²',
        sub: 'Square Loss',
        fwd: 'L=${g.loss.toStringAsFixed(2)}',
        bwd: '∂L=1.00',
      ),
    ];

    const boxW = 80.0;
    const boxH = 62.0;
    const boxY = 50.0;
    const midY = boxY + boxH / 2;

    // Arrows between nodes
    final linePaint = Paint()
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 1.8;
    for (var i = 0; i < nodes.length - 1; i++) {
      final x1 = nodes[i].cx + boxW / 2;
      final x2 = nodes[i + 1].cx - boxW / 2;
      canvas.drawLine(Offset(x1, midY), Offset(x2, midY), linePaint);
      final arrow = Path()
        ..moveTo(x2, midY)
        ..lineTo(x2 - 6, midY - 4)
        ..lineTo(x2 - 6, midY + 4)
        ..close();
      canvas.drawPath(arrow, Paint()..color = const Color(0xFF64748B));
    }

    for (final n in nodes) {
      _drawText(canvas, n.fwd, Offset(n.cx, 28), _forwardColor, fontSize: 10.5);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(n.cx, midY), width: boxW, height: boxH),
        const Radius.circular(11),
      );
      canvas.drawRRect(rect, Paint()..color = Colors.white);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = AppColors.maroon
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      _drawText(canvas, n.title, Offset(n.cx, midY - 9), AppColors.ink, fontSize: 11);
      _drawText(
        canvas,
        n.sub,
        Offset(n.cx, midY + 11),
        AppColors.muted,
        fontSize: 9.5,
        weight: FontWeight.w500,
      );
      if (showBackward) {
        _drawText(canvas, n.bwd, Offset(n.cx, 136), _backwardColor, fontSize: 10.5);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CompGraphPainter old) =>
      old.graph.w != graph.w ||
      old.graph.x != graph.x ||
      old.graph.b != graph.b ||
      old.graph.y != graph.y ||
      old.showBackward != showBackward;
}

class _LossPainter extends CustomPainter {
  final List<double> losses;
  _LossPainter({required this.losses});

  @override
  void paint(Canvas canvas, Size size) {
    if (losses.isEmpty) return;
    const pad = 10.0;
    final w = math.max(10.0, size.width - pad * 2);
    final h = math.max(10.0, size.height - pad * 2);
    final maxL = math.max(1e-6, losses.reduce(math.max));

    double sx(int i) =>
        losses.length == 1 ? pad + w / 2 : pad + (i / (losses.length - 1)) * w;
    double sy(double v) => pad + h - (v / maxL) * h;

    canvas.drawLine(
      Offset(pad, pad + h),
      Offset(pad + w, pad + h),
      Paint()
        ..color = AppColors.line
        ..strokeWidth = 1,
    );

    final path = Path();
    for (var i = 0; i < losses.length; i++) {
      final pt = Offset(sx(i), sy(losses[i]));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.maroon
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _LossPainter old) =>
      old.losses.length != losses.length;
}
