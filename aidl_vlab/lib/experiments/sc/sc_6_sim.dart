import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme.dart';
import 'sc_6_math.dart';

const Color _posBit = Color(0xFF1E9E5A);
const Color _negBit = Color(0xFFD93025);

/// Interactive Discrete Hopfield Network (DHN) & BAM simulation for SC-6.
class Sc6Simulation extends StatefulWidget {
  const Sc6Simulation({super.key});

  @override
  State<Sc6Simulation> createState() => _Sc6SimulationState();
}

class _Sc6SimulationState extends State<Sc6Simulation> {
  Sc6NetworkType _type = Sc6NetworkType.dhn;
  List<int> _pattern1 = List<int>.from(sc6DefaultPattern1);
  List<int> _pattern2 = List<int>.from(sc6DefaultPattern2);
  List<int> _testPattern = List<int>.from(sc6DefaultTestPattern);
  Sc6RecallResult? _result;
  int _stepIdx = 0;

  void _flip(List<int> target, int idx) {
    setState(() {
      target[idx] = -target[idx];
      _result = null;
      _stepIdx = 0;
    });
  }

  void _runRecall() {
    final res = sc6TrainAndRecall(
      type: _type,
      pattern1: _pattern1,
      pattern2: _pattern2,
      testPattern: _testPattern,
    );
    setState(() {
      _result = res;
      _stepIdx = res.steps.length - 1;
    });
  }

  void _stepForward() {
    if (_result == null) {
      final res = sc6TrainAndRecall(
        type: _type,
        pattern1: _pattern1,
        pattern2: _pattern2,
        testPattern: _testPattern,
      );
      setState(() {
        _result = res;
        _stepIdx = 0;
      });
      return;
    }
    setState(() {
      _stepIdx = (_stepIdx + 1) % _result!.steps.length;
    });
  }

  void _reset() {
    setState(() {
      _pattern1 = List<int>.from(sc6DefaultPattern1);
      _pattern2 = List<int>.from(sc6DefaultPattern2);
      _testPattern = List<int>.from(sc6DefaultTestPattern);
      _result = null;
      _stepIdx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final weights =
        _result?.weightMatrix ?? sc6ComputeWeightMatrix(_pattern1, _pattern2);
    final activeState =
        _result != null ? _result!.steps[_stepIdx] : _testPattern;
    final energy = _result != null
        ? _result!.energies[_stepIdx]
        : sc6HopfieldEnergy(weights, _testPattern);

    String matchText = '—';
    if (_result != null) {
      if (sc6PatternsEqual(_result!.recalled, _pattern1)) {
        matchText = 'Pattern 1';
      } else if (sc6PatternsEqual(_result!.recalled, _pattern2)) {
        matchText = 'Pattern 2';
      } else {
        matchText = 'Spurious';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildControlsCard(),
        const SizedBox(height: 12),
        _buildNetworkCard(activeState, weights),
        const SizedBox(height: 12),
        _buildKpiRow(matchText, energy),
        const SizedBox(height: 12),
        _buildMatrixCard(weights),
      ],
    );
  }

  Widget _buildControlsCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'NETWORK & BIPOLAR PATTERNS',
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
                label: const Text('DHN (Hopfield)'),
                selected: _type == Sc6NetworkType.dhn,
                onSelected: (_) => setState(() {
                  _type = Sc6NetworkType.dhn;
                  _result = null;
                  _stepIdx = 0;
                }),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _type == Sc6NetworkType.dhn
                      ? AppColors.maroon
                      : AppColors.ink,
                ),
              ),
              ChoiceChip(
                label: const Text('BAM (Associative)'),
                selected: _type == Sc6NetworkType.bam,
                onSelected: (_) => setState(() {
                  _type = Sc6NetworkType.bam;
                  _result = null;
                  _stepIdx = 0;
                }),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _type == Sc6NetworkType.bam
                      ? AppColors.maroon
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _PatternRow(
            label: 'Pattern 1',
            bits: _pattern1,
            onFlip: (i) => _flip(_pattern1, i),
          ),
          const SizedBox(height: 8),
          _PatternRow(
            label: 'Pattern 2',
            bits: _pattern2,
            onFlip: (i) => _flip(_pattern2, i),
          ),
          const SizedBox(height: 8),
          _PatternRow(
            label: 'Noisy Input',
            bits: _testPattern,
            onFlip: (i) => _flip(_testPattern, i),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _runRecall,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Train & Recall'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _stepForward,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Step'),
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

  Widget _buildNetworkCard(List<int> activeState, List<List<int>> weights) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                _type == Sc6NetworkType.dhn
                    ? 'Discrete Hopfield Network (DHN)'
                    : 'Bidirectional Associative Memory',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (_result != null)
                Text(
                  'Step ${_stepIdx + 1}/${_result!.steps.length}',
                  style: const TextStyle(
                    fontSize: 11.5,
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
              painter: _AssociativePainter(
                type: _type,
                inputBits: _testPattern,
                stateBits: activeState,
                weights: weights,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: const [
              _LegendDot(color: _posBit, label: 'Active (+1)'),
              _LegendDot(color: _negBit, label: 'Inactive (−1)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(String matchText, double energy) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _KpiTile(
          label: 'Iterations',
          value: _result == null ? '—' : '${_result!.iterations}',
        ),
        _KpiTile(
          label: 'Recalled Match',
          value: matchText,
          valueColor: matchText == 'Pattern 1' || matchText == 'Pattern 2'
              ? AppColors.right
              : AppColors.ink,
        ),
        _KpiTile(label: 'Energy (E)', value: energy.toStringAsFixed(1)),
      ],
    );
  }

  Widget _buildMatrixCard(List<List<int>> w) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hebbian Weight Matrix (W)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Wᵢⱼ = p₁ᵢ·p₁ⱼ + p₂ᵢ·p₂ⱼ with zero diagonal (Wᵢᵢ = 0).',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 32,
              dataRowMinHeight: 30,
              dataRowMaxHeight: 34,
              horizontalMargin: 10,
              columnSpacing: 18,
              columns: [
                const DataColumn(label: Text(' ', style: TextStyle(fontWeight: FontWeight.w700))),
                for (var j = 0; j < w.length; j++)
                  DataColumn(label: Text('x${j + 1}', style: const TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: [
                for (var i = 0; i < w.length; i++)
                  DataRow(
                    cells: [
                      DataCell(Text('x${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                      for (var j = 0; j < w[i].length; j++)
                        DataCell(Text(
                          '${w[i][j]}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: w[i][j] > 0
                                ? AppColors.tip
                                : w[i][j] < 0
                                    ? AppColors.wrong
                                    : AppColors.muted,
                          ),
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

class _PatternRow extends StatelessWidget {
  final String label;
  final List<int> bits;
  final ValueChanged<int> onFlip;

  const _PatternRow({
    required this.label,
    required this.bits,
    required this.onFlip,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        for (var i = 0; i < bits.length; i++)
          Material(
            color: bits[i] == 1 ? _posBit : _negBit,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => onFlip(i),
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 34,
                height: 30,
                child: Center(
                  child: Text(
                    bits[i] == 1 ? '+1' : '−1',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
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
      constraints: const BoxConstraints(minWidth: 100, maxWidth: 200),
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
                  fontSize: 14.5,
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

void _drawBitNode(Canvas canvas, Offset center, String top, String bot, Color color) {
  canvas.drawCircle(center, 20, Paint()..color = color);
  canvas.drawCircle(
    center,
    20,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  final tp = TextPainter(
    text: TextSpan(
      text: '$top\n$bot',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 9.5,
        height: 1.1,
        fontWeight: FontWeight.w800,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
}

class _AssociativePainter extends CustomPainter {
  final Sc6NetworkType type;
  final List<int> inputBits;
  final List<int> stateBits;
  final List<List<int>> weights;

  _AssociativePainter({
    required this.type,
    required this.inputBits,
    required this.stateBits,
    required this.weights,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final n = stateBits.length;

    if (type == Sc6NetworkType.dhn) {
      final cx = w / 2;
      final cy = h / 2;
      final r = math.min(w, h) * 0.34;
      final pos = [
        for (var i = 0; i < n; i++)
          Offset(
            cx + r * math.cos(i * 2 * math.pi / n - math.pi / 2),
            cy + r * math.sin(i * 2 * math.pi / n - math.pi / 2),
          ),
      ];

      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          final wij = weights[i][j];
          if (wij == 0) continue;
          canvas.drawLine(
            pos[i],
            pos[j],
            Paint()
              ..color = (wij > 0 ? AppColors.tip : AppColors.wrong)
                  .withValues(alpha: 0.45)
              ..strokeWidth = 1.6 + wij.abs() * 0.8,
          );
        }
      }

      for (var i = 0; i < n; i++) {
        _drawBitNode(
          canvas,
          pos[i],
          'x${i + 1}',
          stateBits[i] == 1 ? '+1' : '−1',
          stateBits[i] == 1 ? _posBit : _negBit,
        );
      }
    } else {
      final leftX = w * 0.24;
      final rightX = w * 0.76;
      final leftPos = [
        for (var i = 0; i < n; i++)
          Offset(leftX, 28.0 + i * ((h - 56.0) / math.max(1, n - 1))),
      ];
      final rightPos = [
        for (var i = 0; i < n; i++)
          Offset(rightX, 28.0 + i * ((h - 56.0) / math.max(1, n - 1))),
      ];

      for (var i = 0; i < n; i++) {
        for (var j = 0; j < n; j++) {
          final wij = weights[i][j];
          canvas.drawLine(
            leftPos[i],
            rightPos[j],
            Paint()
              ..color = (wij >= 0 ? AppColors.tip : AppColors.wrong)
                  .withValues(alpha: 0.28)
              ..strokeWidth = 1.2,
          );
        }
      }

      for (var i = 0; i < n; i++) {
        _drawBitNode(
          canvas,
          leftPos[i],
          'x${i + 1}',
          inputBits[i] == 1 ? '+1' : '−1',
          inputBits[i] == 1 ? _posBit : _negBit,
        );
        _drawBitNode(
          canvas,
          rightPos[i],
          'y${i + 1}',
          stateBits[i] == 1 ? '+1' : '−1',
          stateBits[i] == 1 ? _posBit : _negBit,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AssociativePainter old) =>
      old.type != type ||
      old.inputBits != inputBits ||
      old.stateBits != stateBits ||
      old.weights != weights;
}
