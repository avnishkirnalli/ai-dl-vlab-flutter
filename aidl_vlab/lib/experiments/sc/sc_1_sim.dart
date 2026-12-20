import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'sc_1_math.dart';

/// Interactive McCulloch-Pitts Neuron & Logic Gate Builder simulation for SC-1.
class Sc1Simulation extends StatefulWidget {
  const Sc1Simulation({super.key});

  @override
  State<Sc1Simulation> createState() => _Sc1SimulationState();
}

class _Sc1SimulationState extends State<Sc1Simulation> {
  bool _gateMode = true;
  Sc1LogicGate _selectedGate = Sc1LogicGate.and;
  int _numInputs = 2;
  List<int> _inputs = [1, 1];
  List<double> _weights = [1.0, 1.0];
  double _threshold = 2.0;

  // Animation stage: 0 idle, 1 inputs, 2 weights, 3 sum, 4 threshold, 5 output
  int _stage = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _applyGate(Sc1LogicGate gate) {
    final cfg = sc1GateConfigs[gate]!;
    _stopAnim();
    setState(() {
      _selectedGate = gate;
      _numInputs = cfg.weights.length;
      _weights = List<double>.from(cfg.weights);
      _threshold = cfg.threshold;
      _inputs = List<int>.filled(_numInputs, 0);
      _stage = 0;
    });
  }

  void _setNumInputs(int n) {
    _stopAnim();
    setState(() {
      _numInputs = n;
      _inputs = List<int>.filled(n, 0);
      _weights = List<double>.filled(n, 1.0);
      _stage = 0;
    });
  }

  void _runAnim() {
    _stopAnim();
    setState(() => _stage = 1);
    _timer = Timer.periodic(const Duration(milliseconds: 650), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_stage >= 5) {
        t.cancel();
        return;
      }
      setState(() => _stage++);
    });
  }

  void _stepAnim() {
    _stopAnim();
    setState(() => _stage = _stage >= 5 ? 0 : _stage + 1);
  }

  void _stopAnim() {
    _timer?.cancel();
    _timer = null;
  }

  void _resetAnim() {
    _stopAnim();
    setState(() => _stage = 0);
  }

  @override
  Widget build(BuildContext context) {
    final sum = sc1WeightedSum(_inputs, _weights);
    final output = sum >= _threshold ? 1 : 0;
    final truthRows = sc1GenerateTruthTable(
      weights: _weights,
      threshold: _threshold,
      targetGate: _gateMode ? _selectedGate : null,
    );
    final matchCount = _gateMode
        ? truthRows.where((r) => r.correct == true).length
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildModeCard(),
        const SizedBox(height: 12),
        _buildNeuronVisualCard(sum, output),
        const SizedBox(height: 12),
        _buildControlsCard(),
        const SizedBox(height: 12),
        _buildTruthTableCard(truthRows, matchCount),
      ],
    );
  }

  Widget _buildModeCard() {
    final cfg = sc1GateConfigs[_selectedGate]!;
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MODE & PRESET',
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
              _PillBtn(
                label: 'Logic Gate Builder',
                selected: _gateMode,
                onTap: () => setState(() => _gateMode = true),
              ),
              _PillBtn(
                label: 'Manual Mode',
                selected: !_gateMode,
                onTap: () => setState(() => _gateMode = false),
              ),
            ],
          ),
          if (_gateMode) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final entry in sc1GateConfigs.entries)
                  ChoiceChip(
                    label: Text(entry.value.label),
                    selected: _selectedGate == entry.key,
                    onSelected: (_) => _applyGate(entry.key),
                    selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _selectedGate == entry.key
                          ? AppColors.maroon
                          : AppColors.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: cfg.linearlySeparable ? AppColors.cream : AppColors.wrongBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: cfg.linearlySeparable
                      ? AppColors.line
                      : AppColors.wrong.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                cfg.note,
                style: TextStyle(
                  fontSize: 12,
                  color: cfg.linearlySeparable ? AppColors.muted : AppColors.wrong,
                  fontWeight:
                      cfg.linearlySeparable ? FontWeight.w500 : FontWeight.w600,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            SimSlider(
              label: 'Number of Inputs',
              value: _numInputs.toDouble(),
              min: 1,
              max: 4,
              divisions: 3,
              format: (v) => '${v.round()}',
              onChanged: (v) => _setNumInputs(v.round()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNeuronVisualCard(double sum, int output) {
    final stageLabels = [
      'Idle — tap Run or Step to animate signal flow',
      '1. Binary inputs xᵢ enter the neuron',
      '2. Inputs multiply by synaptic weights wᵢ',
      '3. Weighted sum Σ(xᵢ·wᵢ) = ${sum.toStringAsFixed(2)}',
      '4. Compare Σ (${sum.toStringAsFixed(2)}) >= θ (${_threshold.toStringAsFixed(2)})',
      '5. Neuron fires y = $output',
    ];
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
              const Text(
                'MP-Neuron Network',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: output == 1 ? AppColors.rightBg : AppColors.cream,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: output == 1 ? AppColors.right : AppColors.line,
                  ),
                ),
                child: Text(
                  'y = $output',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: output == 1 ? AppColors.right : AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 205,
            child: CustomPaint(
              painter: _MpNeuronPainter(
                inputs: _inputs,
                weights: _weights,
                threshold: _threshold,
                weightedSum: sum,
                output: output,
                stage: _stage,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            stageLabels[_stage.clamp(0, stageLabels.length - 1)],
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _runAnim,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Run'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 40),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _stepAnim,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Step'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
              ),
              OutlinedButton.icon(
                onPressed: _resetAnim,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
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
            'INPUTS, WEIGHTS & THRESHOLD',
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
              for (var i = 0; i < _inputs.length; i++)
                _PillBtn(
                  label: 'x${i + 1} = ${_inputs[i]}',
                  selected: _inputs[i] == 1,
                  onTap: () => setState(() => _inputs[i] = _inputs[i] == 1 ? 0 : 1),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _weights.length; i++)
            SimSlider(
              label: 'Weight w${i + 1}',
              value: _weights[i].clamp(-2.0, 2.0),
              min: -2.0,
              max: 2.0,
              divisions: 40,
              format: (v) => v.toStringAsFixed(1),
              onChanged: (v) => setState(
                () => _weights[i] = double.parse(v.toStringAsFixed(1)),
              ),
            ),
          SimSlider(
            label: 'Threshold (θ)',
            value: _threshold.clamp(-2.0, 4.0),
            min: -2.0,
            max: 4.0,
            divisions: 60,
            format: (v) => v.toStringAsFixed(1),
            onChanged: (v) => setState(
              () => _threshold = double.parse(v.toStringAsFixed(1)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTruthTableCard(List<Sc1TruthRow> rows, int? matchCount) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                'Truth Table',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (matchCount != null)
                Text(
                  '$matchCount / ${rows.length} match ${sc1GateConfigs[_selectedGate]!.label}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: matchCount == rows.length
                        ? AppColors.right
                        : AppColors.wrong,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 34,
              dataRowMinHeight: 30,
              dataRowMaxHeight: 36,
              horizontalMargin: 10,
              columnSpacing: 16,
              columns: [
                const DataColumn(label: Text('Inputs', style: TextStyle(fontWeight: FontWeight.w700))),
                const DataColumn(label: Text('Σ w·x', style: TextStyle(fontWeight: FontWeight.w700))),
                const DataColumn(label: Text('y', style: TextStyle(fontWeight: FontWeight.w700))),
                if (_gateMode) ...[
                  const DataColumn(label: Text('Target', style: TextStyle(fontWeight: FontWeight.w700))),
                  const DataColumn(label: Text('Match', style: TextStyle(fontWeight: FontWeight.w700))),
                ],
              ],
              rows: [
                for (final r in rows)
                  DataRow(
                    cells: [
                      DataCell(Text(r.inputs.join(' '), style: const TextStyle(fontSize: 12))),
                      DataCell(Text(r.weightedSum.toStringAsFixed(1), style: const TextStyle(fontSize: 12))),
                      DataCell(Text('${r.actual}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                      if (_gateMode) ...[
                        DataCell(Text('${r.expected}', style: const TextStyle(fontSize: 12))),
                        DataCell(
                          Icon(
                            r.correct == true
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            size: 16,
                            color: r.correct == true
                                ? AppColors.right
                                : AppColors.wrong,
                          ),
                        ),
                      ],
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
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

void _drawCentered(
  Canvas canvas,
  String text,
  Offset center,
  Color color, {
  double fontSize = 11,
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

class _MpNeuronPainter extends CustomPainter {
  final List<int> inputs;
  final List<double> weights;
  final double threshold;
  final double weightedSum;
  final int output;
  final int stage;

  _MpNeuronPainter({
    required this.inputs,
    required this.weights,
    required this.threshold,
    required this.weightedSum,
    required this.output,
    required this.stage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final n = inputs.length;

    final inX = math.max(30.0, w * 0.14);
    final sumX = w * 0.50;
    final actX = w * 0.72;
    final outX = math.min(w - 28.0, w * 0.90);
    final cy = h * 0.5;

    final sumPos = Offset(sumX, cy);
    final actPos = Offset(actX, cy);
    final outPos = Offset(outX, cy);

    // Draw input nodes and edges
    for (var i = 0; i < n; i++) {
      final iy = n == 1 ? cy : 32.0 + i * ((h - 64.0) / (n - 1));
      final inPos = Offset(inX, iy);
      final isEdgeActive = stage >= 2;
      final isInActive = inputs[i] == 1;

      canvas.drawLine(
        inPos,
        sumPos,
        Paint()
          ..color = isEdgeActive
              ? AppColors.right
              : (weights[i] < 0 ? AppColors.wrong.withValues(alpha: 0.65) : const Color(0xFF94A3B8))
          ..strokeWidth = isEdgeActive ? 2.6 : 1.6,
      );

      final mid = Offset((inPos.dx + sumPos.dx) * 0.5, (inPos.dy + sumPos.dy) * 0.5 - 9);
      _drawCentered(
        canvas,
        'w=${weights[i].toStringAsFixed(1)}',
        mid,
        weights[i] < 0 ? AppColors.wrong : AppColors.ink,
        fontSize: 9.5,
      );

      canvas.drawCircle(
        inPos,
        18,
        Paint()
          ..color = isInActive
              ? AppColors.maroon.withValues(alpha: stage >= 1 ? 0.25 : 0.14)
              : AppColors.cream,
      );
      canvas.drawCircle(
        inPos,
        18,
        Paint()
          ..color = (stage >= 1 || isInActive) ? AppColors.maroon : AppColors.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      _drawCentered(canvas, 'x${i + 1}:${inputs[i]}', inPos, AppColors.ink, fontSize: 10);
    }

    // Sum -> Activation -> Output edges
    canvas.drawLine(
      sumPos,
      actPos,
      Paint()
        ..color = stage >= 3 ? AppColors.right : const Color(0xFF94A3B8)
        ..strokeWidth = stage >= 3 ? 2.6 : 1.8,
    );
    canvas.drawLine(
      actPos,
      outPos,
      Paint()
        ..color = stage >= 5 ? AppColors.right : const Color(0xFF94A3B8)
        ..strokeWidth = stage >= 5 ? 2.6 : 1.8,
    );

    // Sum node
    canvas.drawCircle(
      sumPos,
      24,
      Paint()..color = stage >= 3 ? AppColors.tipBg : Colors.white,
    );
    canvas.drawCircle(
      sumPos,
      24,
      Paint()
        ..color = stage >= 3 ? AppColors.tip : const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    _drawCentered(
      canvas,
      'Σ ${weightedSum.toStringAsFixed(1)}',
      sumPos,
      AppColors.ink,
      fontSize: 10,
    );

    // Threshold node
    final rect = Rect.fromCenter(center: actPos, width: 46, height: 34);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()..color = stage >= 4 ? AppColors.blush : Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()
        ..color = stage >= 4 ? AppColors.maroon : const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _drawCentered(
      canvas,
      '≥${threshold.toStringAsFixed(1)}',
      actPos,
      AppColors.ink,
      fontSize: 9.5,
    );

    // Output node
    canvas.drawCircle(
      outPos,
      19,
      Paint()..color = output == 1 ? AppColors.rightBg : Colors.white,
    );
    canvas.drawCircle(
      outPos,
      19,
      Paint()
        ..color = output == 1 ? AppColors.right : AppColors.muted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    _drawCentered(
      canvas,
      'y=$output',
      outPos,
      output == 1 ? AppColors.right : AppColors.ink,
      fontSize: 10.5,
    );
  }

  @override
  bool shouldRepaint(covariant _MpNeuronPainter old) =>
      old.inputs != inputs ||
      old.weights != weights ||
      old.threshold != threshold ||
      old.weightedSum != weightedSum ||
      old.output != output ||
      old.stage != stage;
}
