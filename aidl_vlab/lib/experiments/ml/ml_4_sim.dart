import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_4_math.dart';

const _classColors = [Color(0xFF3D7191), Color(0xFFA24D64)];

class Ml4Simulation extends StatefulWidget {
  const Ml4Simulation({super.key});

  @override
  State<Ml4Simulation> createState() => _Ml4SimulationState();
}

class _Ml4SimulationState extends State<Ml4Simulation> {
  double _trainingPercent = 75;
  int _foldCount = 5;
  double _positivePercent = 40;
  double _threshold = 0.5;
  int _selectedFold = 0;

  late List<Ml4Sample> _samples;
  late Ml4Split _split;
  late List<List<Ml4Sample>> _folds;
  late List<Ml4ScoredSample> _testScores;
  late Ml4Rates _rates;
  late List<Ml4RocPoint> _roc;
  late List<double> _foldAccuracies;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    _samples = makeMl4Data(positivePercent: _positivePercent);
    _split = splitMl4Data(_samples, _trainingPercent);
    _folds = makeMl4Folds(_samples, _foldCount);
    _testScores = scoreMl4Samples(_split.train, _split.test);
    _rates = calculateMl4Rates(_testScores, _threshold);
    _roc = calculateMl4RocPoints(_testScores);
    _foldAccuracies = calculateMl4FoldAccuracies(_samples, _folds);
    _selectedFold = math.min(_selectedFold, _foldCount - 1).toInt();
  }

  void _setTrainingPercent(double value) {
    setState(() {
      _trainingPercent = value;
      _recompute();
    });
  }

  void _setFoldCount(double value) {
    setState(() {
      _foldCount = value.round();
      _selectedFold = 0;
      _recompute();
    });
  }

  void _setPositivePercent(double value) {
    setState(() {
      _positivePercent = value;
      _recompute();
    });
  }

  void _setThreshold(double value) {
    setState(() {
      _threshold = value;
      _recompute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedFold = _selectedFold;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MACHINE LEARNING · ML-4',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Model Evaluation & Cross-Validation',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hold out data to estimate how a model performs on examples it has not seen. The same small 5-nearest-neighbor classifier is used throughout.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Evaluation controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Training share',
                  value: _trainingPercent,
                  min: 50,
                  max: 85,
                  divisions: 7,
                  format: (value) => '${value.round()}%',
                  onChanged: _setTrainingPercent,
                ),
                SimSlider(
                  label: 'Folds (K)',
                  value: _foldCount.toDouble(),
                  min: 3,
                  max: 8,
                  divisions: 5,
                  format: (value) => value.round().toString(),
                  onChanged: _setFoldCount,
                ),
                SimSlider(
                  label: 'Class 1 share',
                  value: _positivePercent,
                  min: 20,
                  max: 80,
                  divisions: 6,
                  format: (value) => '${value.round()}%',
                  onChanged: _setPositivePercent,
                ),
                SimSlider(
                  label: 'Threshold',
                  value: _threshold,
                  min: 0.05,
                  max: 0.95,
                  divisions: 18,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: _setThreshold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'One train/test split',
                  'Filled dots train the model; outlined dots are held out.',
                ),
                const SizedBox(height: 12),
                _SplitGroup(
                  label: 'Train',
                  samples: _split.train,
                  isTest: false,
                ),
                const SizedBox(height: 12),
                _SplitGroup(label: 'Test', samples: _split.test, isTest: true),
                const SizedBox(height: 10),
                const Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    _ClassLegend(color: Color(0xFF3D7191), label: 'Class 0'),
                    _ClassLegend(color: Color(0xFFA24D64), label: 'Class 1'),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Each class is shuffled and split separately, so both sides keep examples from each class.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'K-fold validation',
                  'Each round validates on one fold and trains on the rest.',
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var index = 0; index < _folds.length; index++)
                      _FoldPicker(
                        index: index,
                        count: _folds[index].length,
                        selected: selectedFold == index,
                        onTap: () => setState(() => _selectedFold = index),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Selected validation round: fold ${selectedFold + 1}.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Held-out test results',
                  'Threshold changes which probability scores become class 1.',
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 8) / 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: width,
                          child: _MetricCard(
                            label: 'Accuracy',
                            value: formatMl4Percent(_rates.accuracy),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _MetricCard(
                            label: 'Precision',
                            value: formatMl4Percent(_rates.precision),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _MetricCard(
                            label: 'Recall',
                            value: formatMl4Percent(_rates.recall),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: _MetricCard(
                            label: 'F1-score',
                            value: formatMl4Percent(_rates.f1),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Confusion matrix · actual rows, predicted columns',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 40,
                    dataRowMinHeight: 48,
                    dataRowMaxHeight: 52,
                    columns: const [
                      DataColumn(label: Text('Actual ↓ / Predicted →')),
                      DataColumn(label: Text('0')),
                      DataColumn(label: Text('1')),
                    ],
                    rows: [
                      DataRow(
                        cells: [
                          const DataCell(Text('0')),
                          DataCell(_ConfusionCell(_rates.tn, 'TN')),
                          DataCell(_ConfusionCell(_rates.fp, 'FP')),
                        ],
                      ),
                      DataRow(
                        cells: [
                          const DataCell(Text('1')),
                          DataCell(_ConfusionCell(_rates.fn, 'FN')),
                          DataCell(_ConfusionCell(_rates.tp, 'TP')),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'TP/TN are correct positive/negative predictions; FP/FN are false alarms and missed positives. A zero denominator gives 0%.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'ROC and score variation',
                  'The operating point on the ROC curve moves with your threshold.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 400 / 280,
                  caption: 'Threshold ${_threshold.toStringAsFixed(2)}',
                  child: CustomPaint(
                    painter: _RocPainter(points: _roc, rates: _rates),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 14),
                _sectionHeading(
                  'Accuracy across folds',
                  'Select a fold above to inspect its validation round.',
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 24) / 4;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (
                          var index = 0;
                          index < _foldAccuracies.length;
                          index++
                        )
                          SizedBox(
                            width: width,
                            child: _FoldAccuracy(
                              index: index,
                              score: _foldAccuracies[index],
                              selected: index == selectedFold,
                              onTap: () =>
                                  setState(() => _selectedFold = index),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitGroup extends StatelessWidget {
  final String label;
  final List<Ml4Sample> samples;
  final bool isTest;

  const _SplitGroup({
    required this.label,
    required this.samples,
    required this.isTest,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label · ${samples.length}',
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 3,
          runSpacing: 4,
          children: [
            for (final sample in samples)
              Tooltip(
                message:
                    'Sample ${sample.id + 1}, class ${sample.label}, $label',
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isTest ? AppColors.card : _classColors[sample.label],
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _classColors[sample.label],
                      width: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ClassLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _ClassLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    );
  }
}

class _FoldPicker extends StatelessWidget {
  final int index;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FoldPicker({
    required this.index,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? AppColors.maroon : AppColors.ink,
        side: BorderSide(color: selected ? AppColors.maroon : AppColors.line),
        backgroundColor: selected ? AppColors.blush : AppColors.card,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        visualDensity: VisualDensity.compact,
      ),
      child: Text(
        'Fold ${index + 1} · $count',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;

  const _MetricCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 24,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.maroon,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfusionCell extends StatelessWidget {
  final int count;
  final String tag;

  const _ConfusionCell(this.count, this.tag);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(tag, style: const TextStyle(color: AppColors.muted, fontSize: 9)),
      ],
    );
  }
}

class _FoldAccuracy extends StatelessWidget {
  final int index;
  final double score;
  final bool selected;
  final VoidCallback onTap;

  const _FoldAccuracy({
    required this.index,
    required this.score,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? AppColors.blush : AppColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.maroon : AppColors.line,
          ),
        ),
        child: Column(
          children: [
            Text(
              'Fold ${index + 1}',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              height: 34,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: score.clamp(0, 1),
                  child: Container(
                    width: 12,
                    decoration: BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMl4Percent(score),
                style: const TextStyle(
                  color: AppColors.maroonDark,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RocPainter extends CustomPainter {
  final List<Ml4RocPoint> points;
  final Ml4Rates rates;

  const _RocPainter({required this.points, required this.rates});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0;
    const top = 18.0;
    const right = 18.0;
    const bottom = 34.0;
    final plotWidth = math.max(0, size.width - left - right).toDouble();
    final plotHeight = math.max(0, size.height - top - bottom).toDouble();
    final axis = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final gridLevels = [0.0, 0.5, 1.0];
    for (final value in gridLevels) {
      final x = left + value * plotWidth;
      final y = top + (1 - value) * plotHeight;
      canvas.drawLine(Offset(x, top), Offset(x, top + plotHeight), grid);
      canvas.drawLine(Offset(left, y), Offset(left + plotWidth, y), grid);
      _drawLabel(
        canvas,
        value.toStringAsFixed(1),
        Offset(x, top + plotHeight + 8),
        align: TextAlign.center,
      );
      _drawLabel(
        canvas,
        value.toStringAsFixed(1),
        Offset(left - 5, y - 5),
        align: TextAlign.right,
      );
    }

    canvas.drawLine(Offset(left, top), Offset(left, top + plotHeight), axis);
    canvas.drawLine(
      Offset(left, top + plotHeight),
      Offset(left + plotWidth, top + plotHeight),
      axis,
    );
    canvas.drawLine(
      Offset(left, top + plotHeight),
      Offset(left + plotWidth, top),
      Paint()
        ..color = Colors.white54
        ..strokeWidth = 1.2,
    );

    if (points.isNotEmpty) {
      final path = Path();
      for (var index = 0; index < points.length; index++) {
        final point = points[index];
        final offset = Offset(
          left + point.falsePositiveRate * plotWidth,
          top + (1 - point.truePositiveRate) * plotHeight,
        );
        if (index == 0) {
          path.moveTo(offset.dx, offset.dy);
        } else {
          path.lineTo(offset.dx, offset.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.cream
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final operatingPoint = Offset(
      left + rates.falsePositiveRate * plotWidth,
      top + (1 - rates.truePositiveRate) * plotHeight,
    );
    canvas.drawCircle(
      operatingPoint,
      5,
      Paint()..color = const Color(0xFFD18B42),
    );
    canvas.drawCircle(
      operatingPoint,
      5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawLabel(
      canvas,
      'False positive rate',
      Offset(left + plotWidth / 2, size.height - 16),
      align: TextAlign.center,
      fontSize: 9,
    );
    _drawLabel(
      canvas,
      'True positive rate',
      const Offset(3, 5),
      align: TextAlign.left,
      fontSize: 8,
    );
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset offset, {
    TextAlign align = TextAlign.left,
    double fontSize = 9,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white70,
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final dx = switch (align) {
      TextAlign.center => offset.dx - painter.width / 2,
      TextAlign.right => offset.dx - painter.width,
      _ => offset.dx,
    };
    painter.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _RocPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.rates != rates;
  }
}

Widget _lightCard({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

Widget _sectionHeading(String title, String subtitle) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.maroonDark,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 11,
          height: 1.4,
        ),
      ),
    ],
  );
}
