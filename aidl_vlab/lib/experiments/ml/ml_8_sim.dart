import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_8_math.dart';

const _classColors = [Color(0xFF3D7191), Color(0xFFA24D64)];

class Ml8Simulation extends StatefulWidget {
  const Ml8Simulation({super.key});

  @override
  State<Ml8Simulation> createState() => _Ml8SimulationState();
}

class _Ml8SimulationState extends State<Ml8Simulation> {
  double _learningRate = 0.08;
  double _regularization = 0.08;
  bool _polynomial = false;
  double _threshold = 0.5;
  int? _addMode;
  List<Ml8Point> _manualPoints = [];

  late Ml8Split _split;
  late List<Ml8Point> _training;
  late Ml8Model _model;
  late Ml8Evaluation _evaluation;
  late Ml8DecisionSurface _surface;

  @override
  void initState() {
    super.initState();
    _split = splitMl8Data(makeMl8Dataset());
    _recompute();
  }

  void _recompute() {
    _training = [..._split.train, ..._manualPoints];
    _model = trainMl8Logistic(
      samples: _training,
      learningRate: _learningRate,
      regularization: _regularization,
      polynomial: _polynomial,
    );
    _evaluation = evaluateMl8Model(
      model: _model,
      testing: _split.test,
      threshold: _threshold,
    );
    _surface = calculateMl8DecisionSurface(
      model: _model,
      threshold: _threshold,
    );
  }

  void _setLearningRate(double value) {
    setState(() {
      _learningRate = value;
      _recompute();
    });
  }

  void _setRegularization(double value) {
    setState(() {
      _regularization = value;
      _recompute();
    });
  }

  void _setPolynomial(bool value) {
    setState(() {
      _polynomial = value;
      _recompute();
    });
  }

  void _setThreshold(double value) {
    setState(() {
      _threshold = value;
      _recompute();
    });
  }

  void _addPoint(Offset position, Size size) {
    final mode = _addMode;
    if (mode == null) return;
    final point = mapMl8Tap(
      dx: position.dx,
      dy: position.dy,
      width: size.width,
      height: size.height,
      id: 10000 + _manualPoints.length,
      label: mode,
    );
    setState(() {
      _manualPoints = [..._manualPoints, point];
      _recompute();
    });
  }

  void _clearPoints() {
    setState(() {
      _manualPoints = [];
      _recompute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final finalLoss = _model.losses.last;
    final confusion = _evaluation.confusion;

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
                  'MACHINE LEARNING · ML-8',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Logistic Regression',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fit a probability model with gradient descent. Explore cross-entropy loss, regularization, polynomial features, and the precision–recall trade-off set by the decision threshold.',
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
                  'Logistic regression controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Learning rate',
                  value: _learningRate,
                  min: 0.01,
                  max: 0.2,
                  divisions: 19,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: _setLearningRate,
                ),
                SimSlider(
                  label: 'L2 regularization',
                  value: _regularization,
                  min: 0,
                  max: 1,
                  divisions: 50,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: _setRegularization,
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Include quadratic terms',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch.adaptive(
                      value: _polynomial,
                      activeTrackColor: AppColors.maroon,
                      onChanged: _setPolynomial,
                    ),
                  ],
                ),
                SimSlider(
                  label: 'Decision threshold',
                  value: _threshold,
                  min: 0.1,
                  max: 0.9,
                  divisions: 80,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: _setThreshold,
                ),
                const Text(
                  'Drag the slider to move the probability cutoff.',
                  style: TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Add training points',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _AddClassButton(
                      label: 'Class 0',
                      color: _classColors[0],
                      selected: _addMode == 0,
                      onTap: () =>
                          setState(() => _addMode = _addMode == 0 ? null : 0),
                    ),
                    _AddClassButton(
                      label: 'Class 1',
                      color: _classColors[1],
                      selected: _addMode == 1,
                      onTap: () =>
                          setState(() => _addMode = _addMode == 1 ? null : 1),
                    ),
                    OutlinedButton.icon(
                      onPressed: _clearPoints,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Clear added points'),
                    ),
                    Text(
                      'Added samples: ${_manualPoints.length}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                      label: 'Test accuracy',
                      value: formatMl8Percent(_evaluation.accuracy),
                      caption: 'At threshold ${_threshold.toStringAsFixed(2)}',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Precision',
                      value: formatMl8Percent(_evaluation.precision),
                      caption: 'Of predicted positive points',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Recall',
                      value: formatMl8Percent(_evaluation.recall),
                      caption: 'Of actual positive points',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Final cross-entropy',
                      value: finalLoss.toStringAsFixed(3),
                      caption: '${_training.length} training samples',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Probability heatmap',
                  'Color intensity changes with P(class 1); the dark contour is the selected cutoff.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 560 / 390,
                  caption: _addMode == null
                      ? 'Choose a class to add training samples'
                      : 'Tap to add a Class $_addMode training sample',
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) =>
                            _addPoint(details.localPosition, size),
                        child: CustomPaint(
                          size: size,
                          painter: _HeatmapPainter(
                            surface: _surface,
                            test: _split.test,
                            training: _training,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _LegendItem(
                      color: Color(0xFF3D7191),
                      label: 'Class 0 / lower probability',
                    ),
                    _LegendItem(
                      color: Color(0xFFA24D64),
                      label: 'Class 1 / higher probability',
                    ),
                    _LegendItem(
                      color: Colors.white,
                      label: 'White fill: held-out test point',
                      outlined: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Choose Class 0 or Class 1, then tap the plot to add a training sample; the model and heatmap retrain immediately.',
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
                  'Training loss',
                  'Batch gradient descent minimizes binary cross-entropy.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 520 / 190,
                  caption: 'Binary cross-entropy',
                  child: CustomPaint(
                    painter: _LossPainter(losses: _model.losses),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Learned weights · ${_model.weights.length} features',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                for (var index = 0; index < _model.weights.length; index++)
                  _WeightRow(
                    name: ml8FeatureNames[index],
                    value: _model.weights[index],
                  ),
                const SizedBox(height: 12),
                const Text(
                  'Test confusion matrix',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 40,
                    dataRowMinHeight: 44,
                    dataRowMaxHeight: 48,
                    columns: const [
                      DataColumn(label: Text('Actual / Predicted')),
                      DataColumn(label: Text('0')),
                      DataColumn(label: Text('1')),
                    ],
                    rows: [
                      DataRow(
                        cells: [
                          const DataCell(Text('Actual 0')),
                          DataCell(Text('${confusion.trueNegative}')),
                          DataCell(Text('${confusion.falsePositive}')),
                        ],
                      ),
                      DataRow(
                        cells: [
                          const DataCell(Text('Actual 1')),
                          DataCell(Text('${confusion.falseNegative}')),
                          DataCell(Text('${confusion.truePositive}')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.tipBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Probability is not the final label',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'The sigmoid maps a score to a probability. Raising the threshold typically predicts fewer positives, which can increase precision while lowering recall. Quadratic features let the model form curved boundaries; L2 regularization discourages large weights.',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String caption;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 98),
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
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddClassButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _AddClassButton({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: CircleAvatar(backgroundColor: color, radius: 5),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? AppColors.maroon : AppColors.ink,
        backgroundColor: selected ? AppColors.blush : AppColors.card,
        side: BorderSide(color: selected ? AppColors.maroon : AppColors.line),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool outlined;

  const _LegendItem({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 250),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: outlined ? Colors.transparent : color,
              shape: BoxShape.circle,
              border: Border.all(color: color),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightRow extends StatelessWidget {
  final String name;
  final double value;

  const _WeightRow({required this.name, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ),
          SizedBox(
            width: 62,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value.toStringAsFixed(3),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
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

class _HeatmapPainter extends CustomPainter {
  final Ml8DecisionSurface surface;
  final List<Ml8Point> test;
  final List<Ml8Point> training;

  const _HeatmapPainter({
    required this.surface,
    required this.test,
    required this.training,
  });

  Offset _map(double x, double y, Size size) {
    const minX = -2.4;
    const maxX = 2.4;
    const minY = -2.1;
    const maxY = 2.1;
    final viewX = 30 + ((x - minX) / (maxX - minX)) * 520;
    final viewY = 12 + ((maxY - y) / (maxY - minY)) * 350;
    return Offset(viewX / 560 * size.width, viewY / 390 * size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final cell in surface.cells) {
      final color =
          Color.lerp(_classColors[0], _classColors[1], cell.probability) ??
          _classColors[cell.label];
      canvas.drawRect(
        Rect.fromLTWH(
          cell.x / 560 * size.width,
          cell.y / 390 * size.height,
          cell.width / 560 * size.width,
          cell.height / 390 * size.height,
        ),
        Paint()..color = color.withValues(alpha: 0.72),
      );
    }

    for (final boundary in surface.boundaries) {
      canvas.drawLine(
        Offset(boundary.x1 / 560 * size.width, boundary.y1 / 390 * size.height),
        Offset(boundary.x2 / 560 * size.width, boundary.y2 / 390 * size.height),
        Paint()
          ..color = const Color(0xFF291B27)
          ..strokeWidth = 1.2,
      );
    }

    canvas.drawRect(
      Rect.fromLTWH(
        30 / 560 * size.width,
        12 / 390 * size.height,
        520 / 560 * size.width,
        350 / 390 * size.height,
      ),
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    for (final point in test) {
      final center = _map(point.x, point.y, size);
      canvas.drawCircle(center, 4, Paint()..color = Colors.white);
      canvas.drawCircle(
        center,
        4,
        Paint()
          ..color = _classColors[point.label]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    for (final point in training) {
      final center = _map(point.x, point.y, size);
      canvas.drawCircle(
        center,
        3.2,
        Paint()..color = _classColors[point.label],
      );
      canvas.drawCircle(
        center,
        3.2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    _drawLabel(canvas, 'Feature x1', Offset(size.width - 58, size.height - 16));
    _drawLabel(canvas, 'x2', const Offset(4, 14));
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white70, fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.test != test ||
      oldDelegate.training != training;
}

class _LossPainter extends CustomPainter {
  final List<double> losses;

  const _LossPainter({required this.losses});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 28.0;
    const top = 14.0;
    const right = 12.0;
    const bottom = 28.0;
    final width = math.max(0, size.width - left - right).toDouble();
    final height = math.max(0, size.height - top - bottom).toDouble();
    final maximum = losses.fold<double>(
      0.1,
      (value, loss) => math.max(value, loss).toDouble(),
    );
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = top + fraction * height;
      canvas.drawLine(Offset(left, y), Offset(left + width, y), grid);
    }
    if (losses.isNotEmpty) {
      final path = Path();
      for (var index = 0; index < losses.length; index++) {
        final x = left + (index / math.max(1, losses.length - 1)) * width;
        final y = top + (1 - losses[index] / maximum) * height;
        if (index == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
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
    final label = TextPainter(
      text: const TextSpan(
        text: 'Training iteration',
        style: TextStyle(color: Colors.white70, fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    label.paint(canvas, Offset(left + width - label.width, size.height - 16));
  }

  @override
  bool shouldRepaint(covariant _LossPainter oldDelegate) =>
      oldDelegate.losses != losses;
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
