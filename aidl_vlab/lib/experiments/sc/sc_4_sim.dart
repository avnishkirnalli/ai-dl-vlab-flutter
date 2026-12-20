import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'sc_4_math.dart';

/// Interactive Backpropagation & RBF Network simulation for SC-4.
class Sc4Simulation extends StatefulWidget {
  const Sc4Simulation({super.key});

  @override
  State<Sc4Simulation> createState() => _Sc4SimulationState();
}

class _Sc4SimulationState extends State<Sc4Simulation> {
  Sc4NetworkType _type = Sc4NetworkType.backpropagation;
  double _learningRate = 0.2;
  double _x1 = sc4DefaultInputs[0];
  double _x2 = sc4DefaultInputs[1];
  double _target = sc4DefaultTarget;
  Sc4Weights _weights = sc4InitialWeights();
  int _epoch = 0;
  final List<double> _lossHistory = [];
  double? _lastOutGrad;
  List<double>? _lastHiddenGrads;

  void _step([int count = 1]) {
    var w = _weights;
    Sc4StepResult? last;
    final losses = <double>[];
    for (var i = 0; i < count; i++) {
      last = sc4TrainStep(
        type: _type,
        weights: w,
        inputs: [_x1, _x2],
        target: _target,
        learningRate: _learningRate,
      );
      w = last.weights;
      losses.add(last.forward.loss);
    }
    setState(() {
      _weights = w;
      _epoch += count;
      _lossHistory.addAll(losses);
      if (last != null) {
        _lastOutGrad = last.outputGradient;
        _lastHiddenGrads = last.hiddenGradients;
      }
    });
  }

  void _reset({Sc4NetworkType? type}) {
    setState(() {
      if (type != null) _type = type;
      _weights = sc4InitialWeights();
      _epoch = 0;
      _lossHistory.clear();
      _lastOutGrad = null;
      _lastHiddenGrads = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fwd = sc4Forward(
      type: _type,
      weights: _weights,
      inputs: [_x1, _x2],
      target: _target,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildControlsCard(),
        const SizedBox(height: 12),
        _buildKpiRow(fwd),
        const SizedBox(height: 12),
        _buildNetworkCard(fwd),
        if (_lossHistory.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildLossCard(),
        ],
        const SizedBox(height: 12),
        _buildWeightsTableCard(fwd),
      ],
    );
  }

  Widget _buildControlsCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'NETWORK & PARAMETERS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Backpropagation (MLP)'),
                selected: _type == Sc4NetworkType.backpropagation,
                onSelected: (_) => _reset(type: Sc4NetworkType.backpropagation),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _type == Sc4NetworkType.backpropagation
                      ? AppColors.maroon
                      : AppColors.ink,
                ),
              ),
              ChoiceChip(
                label: const Text('RBF Network'),
                selected: _type == Sc4NetworkType.rbf,
                onSelected: (_) => _reset(type: Sc4NetworkType.rbf),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _type == Sc4NetworkType.rbf
                      ? AppColors.maroon
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SimSlider(
            label: 'Learning Rate (η)',
            value: _learningRate,
            min: 0.01,
            max: 1.0,
            divisions: 99,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) => setState(
              () => _learningRate = double.parse(v.toStringAsFixed(2)),
            ),
          ),
          SimSlider(
            label: 'Input x₁',
            value: _x1,
            min: 0,
            max: 1,
            divisions: 20,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _x1 = double.parse(v.toStringAsFixed(2))),
          ),
          SimSlider(
            label: 'Input x₂',
            value: _x2,
            min: 0,
            max: 1,
            divisions: 20,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _x2 = double.parse(v.toStringAsFixed(2))),
          ),
          SimSlider(
            label: 'Target Output (t)',
            value: _target,
            min: 0.05,
            max: 0.95,
            divisions: 18,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) =>
                setState(() => _target = double.parse(v.toStringAsFixed(2))),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _step(1),
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Train Step'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _step(20),
                icon: const Icon(Icons.fast_forward_rounded, size: 18),
                label: const Text('Run 20'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed: _reset,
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

  Widget _buildKpiRow(Sc4ForwardResult fwd) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _KpiTile(label: 'Epoch', value: '$_epoch'),
        _KpiTile(label: 'Output y', value: fwd.output.toStringAsFixed(4)),
        _KpiTile(
          label: 'Error (t − y)',
          value: fwd.error.toStringAsFixed(4),
          valueColor: fwd.error.abs() < 0.05 ? AppColors.right : AppColors.ink,
        ),
        _KpiTile(label: 'Loss (½e²)', value: fwd.loss.toStringAsFixed(5)),
      ],
    );
  }

  Widget _buildNetworkCard(Sc4ForwardResult fwd) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _type == Sc4NetworkType.backpropagation
                ? '2 → 3 → 1 MLP Diagram'
                : '2 → 3 → 1 Gaussian RBF Network',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 215,
            child: CustomPaint(
              painter: _NetworkPainter(
                type: _type,
                inputs: [_x1, _x2],
                hidden: fwd.hiddenOutputs,
                output: fwd.output,
                weights: _weights,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLossCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Training Loss (½e²)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 115,
            child: CustomPaint(
              painter: _LossPainter(losses: _lossHistory),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightsTableCard(Sc4ForwardResult fwd) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hidden Layer Values & Gradients',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (_lastOutGrad != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Output delta δ_out = ${_lastOutGrad!.toStringAsFixed(5)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 34,
              dataRowMinHeight: 30,
              dataRowMaxHeight: 36,
              horizontalMargin: 10,
              columnSpacing: 14,
              columns: const [
                DataColumn(label: Text('Node', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('Activation', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('w_out', style: TextStyle(fontWeight: FontWeight.w700))),
                DataColumn(label: Text('δ_h', style: TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: [
                for (var i = 0; i < 3; i++)
                  DataRow(
                    cells: [
                      DataCell(Text(
                        _type == Sc4NetworkType.backpropagation
                            ? 'h${i + 1}'
                            : 'φ${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      )),
                      DataCell(Text(fwd.hiddenOutputs[i].toStringAsFixed(4), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(_weights.hiddenToOutput[i].toStringAsFixed(4), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(
                        _lastHiddenGrads == null
                            ? '—'
                            : _lastHiddenGrads![i].toStringAsFixed(5),
                        style: const TextStyle(fontSize: 12),
                      )),
                    ],
                  ),
              ],
            ),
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

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _KpiTile({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 120, maxWidth: 220),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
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
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _drawNodeLabel(Canvas canvas, String text, Offset center, Color color) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
}

class _NetworkPainter extends CustomPainter {
  final Sc4NetworkType type;
  final List<double> inputs;
  final List<double> hidden;
  final double output;
  final Sc4Weights weights;

  _NetworkPainter({
    required this.type,
    required this.inputs,
    required this.hidden,
    required this.output,
    required this.weights,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final inX = math.max(28.0, w * 0.14);
    final hidX = w * 0.50;
    final outX = math.min(w - 28.0, w * 0.86);

    final inPos = [Offset(inX, h * 0.30), Offset(inX, h * 0.70)];
    final hidPos = [
      Offset(hidX, h * 0.18),
      Offset(hidX, h * 0.50),
      Offset(hidX, h * 0.82),
    ];
    final outPos = Offset(outX, h * 0.50);

    // Edges: input -> hidden
    for (var j = 0; j < 3; j++) {
      for (var i = 0; i < 2; i++) {
        final wVal = type == Sc4NetworkType.backpropagation
            ? weights.inputToHidden[j][i]
            : 0.5;
        canvas.drawLine(
          inPos[i],
          hidPos[j],
          Paint()
            ..color = (wVal >= 0 ? const Color(0xFF1C7ED6) : AppColors.wrong)
                .withValues(alpha: 0.55)
            ..strokeWidth = 1.2 + math.min(2.5, wVal.abs() * 1.5),
        );
      }
    }

    // Edges: hidden -> output
    for (var j = 0; j < 3; j++) {
      final wVal = weights.hiddenToOutput[j];
      canvas.drawLine(
        hidPos[j],
        outPos,
        Paint()
          ..color = (wVal >= 0 ? AppColors.right : AppColors.wrong)
              .withValues(alpha: 0.72)
          ..strokeWidth = 1.2 + math.min(2.8, wVal.abs() * 1.6),
      );
    }

    // Input nodes
    for (var i = 0; i < 2; i++) {
      canvas.drawCircle(inPos[i], 20, Paint()..color = AppColors.cream);
      canvas.drawCircle(
        inPos[i],
        20,
        Paint()
          ..color = AppColors.maroon
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawNodeLabel(canvas, 'x${i + 1}:${inputs[i].toStringAsFixed(1)}', inPos[i], AppColors.ink);
    }

    // Hidden nodes
    for (var j = 0; j < 3; j++) {
      final prefix = type == Sc4NetworkType.backpropagation ? 'h' : 'φ';
      canvas.drawCircle(hidPos[j], 20, Paint()..color = AppColors.tipBg);
      canvas.drawCircle(
        hidPos[j],
        20,
        Paint()
          ..color = AppColors.tip
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawNodeLabel(
        canvas,
        '$prefix${j + 1}:${hidden[j].toStringAsFixed(2)}',
        hidPos[j],
        AppColors.ink,
      );
    }

    // Output node
    canvas.drawCircle(outPos, 22, Paint()..color = AppColors.rightBg);
    canvas.drawCircle(
      outPos,
      22,
      Paint()
        ..color = AppColors.right
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    _drawNodeLabel(canvas, 'y:${output.toStringAsFixed(2)}', outPos, AppColors.right);
  }

  @override
  bool shouldRepaint(covariant _NetworkPainter old) =>
      old.type != type ||
      old.inputs != inputs ||
      old.output != output ||
      old.weights != weights;
}

class _LossPainter extends CustomPainter {
  final List<double> losses;
  _LossPainter({required this.losses});

  @override
  void paint(Canvas canvas, Size size) {
    if (losses.isEmpty) return;
    const padL = 10.0;
    const padR = 10.0;
    const padT = 8.0;
    const padB = 12.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);
    final maxL = math.max(1e-6, losses.reduce(math.max));

    double sx(int i) =>
        losses.length == 1 ? padL + w / 2 : padL + (i / (losses.length - 1)) * w;
    double sy(double v) => padT + h - (v / maxL) * h;

    canvas.drawLine(
      Offset(padL, padT + h),
      Offset(padL + w, padT + h),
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
