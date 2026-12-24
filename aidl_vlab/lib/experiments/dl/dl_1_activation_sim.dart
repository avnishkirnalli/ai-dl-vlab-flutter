import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_1_activation_math.dart';

class Dl1ActivationSimulation extends StatefulWidget {
  const Dl1ActivationSimulation({super.key});

  @override
  State<Dl1ActivationSimulation> createState() =>
      _Dl1ActivationSimulationState();
}

class _Dl1ActivationSimulationState extends State<Dl1ActivationSimulation> {
  Dl1Activation _activation = Dl1Activation.relu;
  double _input = 1;
  int _layers = 5;

  @override
  Widget build(BuildContext context) {
    final output = dl1ActivationValue(_activation, _input);
    final derivative = dl1ActivationDerivative(_activation, _input);
    final gradient = dl1GradientAfterLayers(derivative.abs(), _layers);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DEEP LEARNING · DL-1',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Activation Function Explorer',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Compare nonlinearities and see how their derivatives affect signals across layers.',
                  style: TextStyle(color: AppColors.muted, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose an activation',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final activation in Dl1Activation.values)
                      ChoiceChip(
                        key: ValueKey('dl1-activation-${activation.name}'),
                        label: Text(activation.label),
                        selected: _activation == activation,
                        onSelected: (_) =>
                            setState(() => _activation = activation),
                        selectedColor: AppColors.blush,
                        side: BorderSide(
                          color: _activation == activation
                              ? AppColors.maroon
                              : AppColors.line,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SimSlider(
                  label: 'Input z',
                  value: _input,
                  min: -5,
                  max: 5,
                  divisions: 100,
                  format: (value) => value.toStringAsFixed(1),
                  onChanged: (value) => setState(() => _input = value),
                ),
                SimSlider(
                  label: 'Layers',
                  value: _layers.toDouble(),
                  min: 1,
                  max: 12,
                  divisions: 11,
                  format: (value) => value.toInt().toString(),
                  onChanged: (value) => setState(() => _layers = value.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SimPanel(
            aspectRatio: 1.55,
            caption: '${_activation.label} output and derivative',
            child: CustomPaint(
              painter: _ActivationCurvePainter(
                activation: _activation,
                input: _input,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metric('Output f(z)', output),
              _metric("Derivative f'(z)", derivative),
              _metric('After $_layers layers', gradient),
            ],
          ),
          const SizedBox(height: 12),
          _card(
            child: Text(
              _activation == Dl1Activation.softmax
                  ? 'Softmax is shown for the first of two logits [z, 0]; its probability is sigmoid(z).'
                  : 'The plotted derivative shows the local gradient. Repeated multiplication can shrink or preserve the signal through a stack of layers.',
              style: const TextStyle(color: AppColors.muted, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, double value) => Container(
    width: 138,
    padding: const EdgeInsets.all(12),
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
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value.toStringAsFixed(4),
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _card({required Widget child}) => Container(
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.line),
  ),
  child: child,
);

class _ActivationCurvePainter extends CustomPainter {
  const _ActivationCurvePainter({
    required this.activation,
    required this.input,
  });

  final Dl1Activation activation;
  final double input;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 24.0;
    final chart = Rect.fromLTWH(
      padding,
      padding,
      size.width - 2 * padding,
      size.height - 2 * padding,
    );
    final gridPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final x = chart.left + chart.width * index / 4;
      final y = chart.top + chart.height * index / 4;
      canvas.drawLine(Offset(x, chart.top), Offset(x, chart.bottom), gridPaint);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }
    _drawCurve(
      canvas,
      chart,
      (x) => dl1ActivationValue(activation, x),
      const Color(0xFFFFB36B),
    );
    _drawCurve(
      canvas,
      chart,
      (x) => dl1ActivationDerivative(activation, x),
      const Color(0xFF6DDBC0),
    );
    final markerX = chart.left + (input + 5) / 10 * chart.width;
    canvas.drawLine(
      Offset(markerX, chart.top),
      Offset(markerX, chart.bottom),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.5,
    );
  }

  void _drawCurve(
    Canvas canvas,
    Rect chart,
    double Function(double) function,
    Color color,
  ) {
    final path = Path();
    for (var index = 0; index <= 100; index++) {
      final x = -5 + 10 * index / 100;
      final value = function(x).clamp(-5.0, 5.0);
      final point = Offset(
        chart.left + index / 100 * chart.width,
        chart.bottom - (value + 5) / 10 * chart.height,
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ActivationCurvePainter oldDelegate) =>
      activation != oldDelegate.activation || input != oldDelegate.input;
}
