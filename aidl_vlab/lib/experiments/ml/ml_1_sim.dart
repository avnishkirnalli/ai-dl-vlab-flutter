import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_1_math.dart';

const _classColors = [Color(0xFF3D7191), Color(0xFFA24D64)];
const _classBackgrounds = [Color(0x553D7191), Color(0x55A24D64)];
const _xMin = -2.5;
const _xMax = 3.5;
const _yMin = -2.0;
const _yMax = 2.5;

class Ml1Simulation extends StatefulWidget {
  const Ml1Simulation({super.key});

  @override
  State<Ml1Simulation> createState() => _Ml1SimulationState();
}

class _Ml1SimulationState extends State<Ml1Simulation> {
  int _maxDepth = 4;
  int _minSamplesLeaf = 3;
  Ml1Criterion _criterion = Ml1Criterion.gini;
  double _noise = 0.2;

  late List<Ml1Sample> _samples;
  late Ml1DatasetSplit _split;
  late Ml1TreeNode _tree;
  late List<Ml1DepthAccuracy> _depthResults;
  bool _hasDataset = false;

  @override
  void initState() {
    super.initState();
    _retrain();
  }

  void _retrain({bool regenerateDataset = false}) {
    if (regenerateDataset || !_hasDataset) {
      _samples = createMl1Dataset(noise: _noise);
      _split = splitMl1Dataset(_samples);
      _hasDataset = true;
    }
    _tree = fitMl1Tree(
      _split.train,
      maxDepth: _maxDepth,
      minSamplesLeaf: _minSamplesLeaf,
      criterion: _criterion,
    );
    _depthResults = ml1AccuracyByDepth(
      train: _split.train,
      test: _split.test,
      minSamplesLeaf: _minSamplesLeaf,
      criterion: _criterion,
    );
  }

  void _changeModel({
    int? maxDepth,
    int? minSamplesLeaf,
    Ml1Criterion? criterion,
    double? noise,
  }) {
    setState(() {
      final noiseChanged = noise != null && noise != _noise;
      if (maxDepth != null) _maxDepth = maxDepth;
      if (minSamplesLeaf != null) _minSamplesLeaf = minSamplesLeaf;
      if (criterion != null) _criterion = criterion;
      if (noise != null) _noise = noise;
      _retrain(regenerateDataset: noiseChanged);
    });
  }

  @override
  Widget build(BuildContext context) {
    final nodeCount = ml1CountNodes(_tree);
    final testIds = _split.test.map((sample) => sample.id).toSet();
    final treeLayout = _createTreeLayout(_tree);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'MACHINE LEARNING · ML-1',
                      style: TextStyle(
                        color: AppColors.maroon,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    _pill('Beginner · Runs on device'),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Decision Tree Visualization and Overfitting',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Train a decision tree on a reproducible two-moons dataset and see how model complexity affects predictions on unseen data.',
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
                  'Model controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Every adjustment retrains the model and refreshes the plots.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                const Text(
                  '160 generated samples · 75/25 stratified split',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                const SizedBox(height: 12),
                SimSlider(
                  label: 'Maximum tree depth',
                  value: _maxDepth.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  format: (value) => value.round().toString(),
                  onChanged: (value) => _changeModel(maxDepth: value.round()),
                ),
                SimSlider(
                  label: 'Minimum samples per leaf',
                  value: _minSamplesLeaf.toDouble(),
                  min: 1,
                  max: 12,
                  divisions: 11,
                  format: (value) => value.round().toString(),
                  onChanged: (value) =>
                      _changeModel(minSamplesLeaf: value.round()),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Splitting criterion',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml1Criterion>(
                  value: _criterion,
                  items: const [
                    (Ml1Criterion.gini, 'Gini impurity', null),
                    (Ml1Criterion.entropy, 'Entropy', null),
                  ],
                  onChanged: (value) => _changeModel(criterion: value),
                ),
                const SizedBox(height: 8),
                SimSlider(
                  label: 'Dataset noise',
                  value: _noise,
                  min: 0,
                  max: 0.45,
                  divisions: 9,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: (value) => _changeModel(noise: value),
                ),
                const Text(
                  'More noise makes the two classes overlap and adds harder examples.',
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
                      label: 'Training accuracy',
                      value: _formatPercent(ml1Accuracy(_tree, _split.train)),
                      caption: '${_split.train.length} training samples',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Test accuracy',
                      value: _formatPercent(ml1Accuracy(_tree, _split.test)),
                      caption: '${_split.test.length} held-out samples',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Tree size',
                      value: '$nodeCount nodes',
                      caption:
                          'Maximum depth $_maxDepth · ${_criterion == Ml1Criterion.gini ? 'Gini' : 'Entropy'}',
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
                  'Decision boundary',
                  'Background color shows each region predicted by the trained tree.',
                  trailing: _pill('2 features'),
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 1.44,
                  caption: 'Held-out test points have a white center',
                  child: CustomPaint(
                    painter: _DecisionBoundaryPainter(
                      tree: _tree,
                      samples: _samples,
                      testIds: testIds,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: const [
                    _LegendItem(color: Color(0xFF3D7191), label: 'Class 0'),
                    _LegendItem(color: Color(0xFFA24D64), label: 'Class 1'),
                    _LegendItem(
                      color: Color(0xFF53656E),
                      label: 'Training sample',
                    ),
                    _LegendItem(
                      color: Colors.white,
                      label: 'Test sample',
                      outlined: true,
                    ),
                  ],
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
                  'Trained decision tree',
                  'Each split tests one feature; leaves predict a class.',
                  trailing: _pill('$nodeCount nodes'),
                ),
                const SizedBox(height: 8),
                Semantics(
                  image: true,
                  label: 'Visualization of the trained decision tree',
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: CustomPaint(
                      size: Size(treeLayout.width, treeLayout.height),
                      painter: _TreePainter(treeLayout.nodes, treeLayout.edges),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Scroll horizontally to inspect wider trees.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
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
                  'Accuracy versus tree depth',
                  'Each depth uses the same training samples and held-out test set.',
                  trailing: _pill('Selected depth: $_maxDepth'),
                ),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 2.05,
                  child: CustomPaint(
                    painter: _AccuracyPainter(
                      results: _depthResults,
                      selectedDepth: _maxDepth,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _LineLegendItem(
                      color: AppColors.maroon,
                      label: 'Training accuracy',
                    ),
                    _LineLegendItem(
                      color: Color(0xFF3D7191),
                      label: 'Test accuracy',
                    ),
                  ],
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
            child: const Text(
              'Explore overfitting: increase the maximum depth and compare training accuracy with test accuracy. Increasing the minimum leaf size or reducing dataset noise can change the learned regions.',
              style: TextStyle(color: AppColors.ink, fontSize: 12, height: 1.5),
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
      constraints: const BoxConstraints(minHeight: 106),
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
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 25,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.maroon,
                  fontSize: 20,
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: outlined ? Border.all(color: AppColors.muted) : null,
          ),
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

class _LineLegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LineLegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 18, height: 3, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    );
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

Widget _pill(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.line),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.maroonDark,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Widget _sectionHeading(
  String title,
  String subtitle, {
  required Widget trailing,
}) {
  return Wrap(
    spacing: 10,
    runSpacing: 6,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      SizedBox(
        width: 220,
        child: Column(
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
        ),
      ),
      trailing,
    ],
  );
}

String _formatPercent(double value) => '${(value * 100).toStringAsFixed(1)}%';

class _PositionedTreeNode {
  final Ml1TreeNode node;
  final double x;
  final double y;

  const _PositionedTreeNode(this.node, this.x, this.y);
}

class _TreeEdge {
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const _TreeEdge(this.x1, this.y1, this.x2, this.y2);
}

class _TreeLayout {
  final double width;
  final double height;
  final List<_PositionedTreeNode> nodes;
  final List<_TreeEdge> edges;

  const _TreeLayout({
    required this.width,
    required this.height,
    required this.nodes,
    required this.edges,
  });
}

_TreeLayout _createTreeLayout(Ml1TreeNode tree) {
  final leafCount = ml1CountLeaves(tree);
  final width = math.max(760, leafCount * 130).toDouble();
  final height = (ml1TreeDepth(tree) + 1) * 84.0 + 24;
  final nodes = <_PositionedTreeNode>[];
  final edges = <_TreeEdge>[];
  var leafIndex = 0;

  double visit(Ml1TreeNode node) {
    final y = 42 + node.depth * 84.0;
    if (node.isLeaf) {
      final x = leafCount == 1 ? width / 2 : 65 + leafIndex * 130.0;
      leafIndex++;
      nodes.add(_PositionedTreeNode(node, x, y));
      return x;
    }

    final leftX = visit(node.left!);
    final rightX = visit(node.right!);
    final x = (leftX + rightX) / 2;
    nodes.add(_PositionedTreeNode(node, x, y));
    edges
      ..add(_TreeEdge(x, y + 26, leftX, y + 84 - 26))
      ..add(_TreeEdge(x, y + 26, rightX, y + 84 - 26));
    return x;
  }

  visit(tree);
  return _TreeLayout(width: width, height: height, nodes: nodes, edges: edges);
}

class _DecisionBoundaryPainter extends CustomPainter {
  final Ml1TreeNode tree;
  final List<Ml1Sample> samples;
  final Set<int> testIds;

  const _DecisionBoundaryPainter({
    required this.tree,
    required this.samples,
    required this.testIds,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const right = 12.0;
    const top = 14.0;
    const bottom = 26.0;
    final plotWidth = size.width - left - right;
    final plotHeight = size.height - top - bottom;
    final plot = Rect.fromLTWH(left, top, plotWidth, plotHeight);

    canvas.drawRect(plot, Paint()..color = AppColors.simBg);
    const columns = 48;
    const rows = 38;
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final x = _xMin + (column + 0.5) / columns * (_xMax - _xMin);
        final y = _yMax - (row + 0.5) / rows * (_yMax - _yMin);
        final predicted = predictMl1Tree(tree, x, y);
        final rect = Rect.fromLTWH(
          left + column / columns * plotWidth,
          top + row / rows * plotHeight,
          plotWidth / columns + 0.4,
          plotHeight / rows + 0.4,
        );
        canvas.drawRect(rect, Paint()..color = _classBackgrounds[predicted]);
      }
    }

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 1;
    for (final value in [-2.0, 0.0, 2.0]) {
      final x = left + (value - _xMin) / (_xMax - _xMin) * plotWidth;
      canvas.drawLine(Offset(x, top), Offset(x, top + plotHeight), gridPaint);
      _paintText(
        canvas,
        value.toStringAsFixed(0),
        Offset(x, size.height - 18),
        color: Colors.white70,
        fontSize: 9,
        centered: true,
      );
    }
    for (final value in [-2.0, 0.0, 2.0]) {
      final y = top + (_yMax - value) / (_yMax - _yMin) * plotHeight;
      canvas.drawLine(Offset(left, y), Offset(left + plotWidth, y), gridPaint);
      _paintText(
        canvas,
        value.toStringAsFixed(0),
        Offset(left - 8, y - 5),
        color: Colors.white70,
        fontSize: 9,
        centered: false,
      );
    }

    canvas.save();
    canvas.clipRect(plot);
    for (final sample in samples) {
      final point = Offset(
        left + (sample.x - _xMin) / (_xMax - _xMin) * plotWidth,
        top + (_yMax - sample.y) / (_yMax - _yMin) * plotHeight,
      );
      final isTest = testIds.contains(sample.id);
      canvas.drawCircle(
        point,
        isTest ? 3.3 : 2.5,
        Paint()..color = isTest ? Colors.white : _classColors[sample.label],
      );
      canvas.drawCircle(
        point,
        isTest ? 3.3 : 2.5,
        Paint()
          ..color = _classColors[sample.label]
          ..style = PaintingStyle.stroke
          ..strokeWidth = isTest ? 1.4 : 0.7,
      );
    }
    canvas.restore();
    _paintText(
      canvas,
      'Feature x1',
      Offset(size.width - right, size.height - 9),
      color: Colors.white70,
      fontSize: 9,
      centered: false,
      rightAligned: true,
    );
  }

  @override
  bool shouldRepaint(_DecisionBoundaryPainter oldDelegate) =>
      oldDelegate.tree != tree ||
      oldDelegate.samples != samples ||
      oldDelegate.testIds != testIds;
}

class _AccuracyPainter extends CustomPainter {
  final List<Ml1DepthAccuracy> results;
  final int selectedDepth;

  const _AccuracyPainter({required this.results, required this.selectedDepth});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const right = 12.0;
    const top = 12.0;
    const bottom = 28.0;
    final plotWidth = size.width - left - right;
    final plotHeight = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    double toX(int depth) => left + (depth - 1) / 7 * plotWidth;
    double toY(double value) => top + (1 - value) * plotHeight;

    for (final value in [0.0, 0.5, 1.0]) {
      final y = toY(value);
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
      _paintText(
        canvas,
        '${(value * 100).round()}%',
        Offset(left - 7, y - 5),
        color: AppColors.muted,
        fontSize: 9,
        centered: false,
        rightAligned: true,
      );
    }
    for (var depth = 1; depth <= 8; depth++) {
      final x = toX(depth);
      canvas.drawLine(
        Offset(x, top),
        Offset(x, size.height - bottom),
        gridPaint,
      );
      _paintText(
        canvas,
        '$depth',
        Offset(x, size.height - 18),
        color: AppColors.muted,
        fontSize: 9,
        centered: true,
      );
    }

    final selectedPaint = Paint()
      ..color = AppColors.maroonLight
      ..strokeWidth = 1.5;
    final selectedX = toX(selectedDepth);
    for (var y = top; y < size.height - bottom; y += 7) {
      canvas.drawLine(
        Offset(selectedX, y),
        Offset(selectedX, math.min(y + 4, size.height - bottom)),
        selectedPaint,
      );
    }

    void drawSeries(double Function(Ml1DepthAccuracy) value, Color color) {
      if (results.isEmpty) return;
      final points = [
        for (final result in results)
          Offset(toX(result.depth), toY(value(result))),
      ];
      final line = Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, line);
      for (final point in points) {
        canvas.drawCircle(point, 3, Paint()..color = color);
      }
    }

    drawSeries((result) => result.train, AppColors.maroon);
    drawSeries((result) => result.test, const Color(0xFF3D7191));
  }

  @override
  bool shouldRepaint(_AccuracyPainter oldDelegate) =>
      oldDelegate.results != results ||
      oldDelegate.selectedDepth != selectedDepth;
}

class _TreePainter extends CustomPainter {
  final List<_PositionedTreeNode> nodes;
  final List<_TreeEdge> edges;

  const _TreePainter(this.nodes, this.edges);

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = const Color(0xFFBCA8A7)
      ..strokeWidth = 1.5;
    for (final edge in edges) {
      canvas.drawLine(
        Offset(edge.x1, edge.y1),
        Offset(edge.x2, edge.y2),
        edgePaint,
      );
    }

    for (final positioned in nodes) {
      final node = positioned.node;
      final rect = Rect.fromCenter(
        center: Offset(positioned.x, positioned.y),
        width: 104,
        height: 52,
      );
      final fill = node.isLeaf
          ? (node.predictedClass == 0
                ? const Color(0xFFE5EFF4)
                : const Color(0xFFF4E6EB))
          : const Color(0xFFF4E8E4);
      final stroke = node.isLeaf
          ? _classColors[node.predictedClass]
          : const Color(0xFFA24D64);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(9)),
        Paint()..color = fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(9)),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      final title = node.isLeaf
          ? 'Class ${node.predictedClass}'
          : 'x${node.feature! + 1} <= ${node.threshold!.toStringAsFixed(2)}';
      final subtitle =
          'n=${node.sampleCount} · p1=${(node.classCounts[1] / math.max(node.sampleCount, 1)).toStringAsFixed(2)}';
      _paintText(
        canvas,
        title,
        Offset(positioned.x, positioned.y - 8),
        color: AppColors.ink,
        fontSize: 10,
        centered: true,
        bold: true,
      );
      _paintText(
        canvas,
        subtitle,
        Offset(positioned.x, positioned.y + 8),
        color: AppColors.muted,
        fontSize: 8,
        centered: true,
      );
    }
  }

  @override
  bool shouldRepaint(_TreePainter oldDelegate) =>
      oldDelegate.nodes != nodes || oldDelegate.edges != edges;
}

void _paintText(
  Canvas canvas,
  String text,
  Offset position, {
  required Color color,
  required double fontSize,
  required bool centered,
  bool rightAligned = false,
  bool bold = false,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  var offset = position;
  if (centered) {
    offset = Offset(position.dx - painter.width / 2, position.dy);
  } else if (rightAligned) {
    offset = Offset(position.dx - painter.width, position.dy);
  }
  painter.paint(canvas, offset);
}
