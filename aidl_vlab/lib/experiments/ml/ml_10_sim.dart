import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_10_math.dart';

class Ml10Simulation extends StatefulWidget {
  const Ml10Simulation({super.key});

  @override
  State<Ml10Simulation> createState() => _Ml10SimulationState();
}

class _Ml10SimulationState extends State<Ml10Simulation> {
  int _treeCount = 18;
  int _depth = 3;
  int _featuresPerSplit = 2;
  bool _bootstrap = true;
  double _noise = 0.25;

  late List<Ml10Point> _points;
  late List<Ml10FeatureSample> _trainSamples;
  late List<Ml10FeatureSample> _testSamples;
  late Ml10Forest _forest;
  late Ml10TreeLayout _treeLayout;
  late List<Ml10BoundaryCell> _boundary;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    _points = makeMl10Dataset(noise: _noise);
    final split = splitMl10Data(_points);
    _trainSamples = toMl10FeatureSamples(split.train);
    _testSamples = toMl10FeatureSamples(split.test);
    _forest = fitMl10Forest(
      trainSamples: _trainSamples,
      testSamples: _testSamples,
      treeCount: _treeCount,
      maxDepth: _depth,
      featuresPerSplit: _featuresPerSplit,
      bootstrap: _bootstrap,
      noise: _noise,
    );
    _treeLayout = makeMl10TreeLayout(_forest.trees.first);
    _boundary = calculateMl10Boundary(_forest.trees);
  }

  void _update(VoidCallback update) {
    setState(() {
      update();
      _recompute();
    });
  }

  int get _oobAvailableCount =>
      _forest.oobVotes.where((votes) => votes[0] + votes[1] > 0).length;

  double? get _oobError {
    if (!_bootstrap || _oobAvailableCount == 0) return null;
    var errors = 0;
    for (var index = 0; index < _forest.oobVotes.length; index++) {
      final votes = _forest.oobVotes[index];
      if (votes[0] + votes[1] == 0) continue;
      final prediction = votes[1] > votes[0] ? 1 : 0;
      if (prediction != _trainSamples[index].label) errors++;
    }
    return errors / _oobAvailableCount;
  }

  @override
  Widget build(BuildContext context) {
    final trainingAccuracy = calculateMl10Accuracy(
      _forest.trees,
      _trainSamples,
    );
    final testAccuracy = calculateMl10Accuracy(_forest.trees, _testSamples);
    final oobError = _oobError;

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
                  'MACHINE LEARNING · ML-10',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Random Forest',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Build an ensemble of randomized decision trees. Bootstrap samples and random feature subsets make individual trees diverse; voting can reduce variance and improve generalization.',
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
                  'Forest controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Number of trees: $_treeCount',
                  value: _treeCount.toDouble(),
                  min: 1,
                  max: 40,
                  divisions: 39,
                  format: (value) => value.round().toString(),
                  onChanged: (value) => _update(() {
                    _treeCount = value.round();
                  }),
                ),
                SimSlider(
                  label: 'Tree depth: $_depth',
                  value: _depth.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  format: (value) => value.round().toString(),
                  onChanged: (value) => _update(() {
                    _depth = value.round();
                  }),
                ),
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Features tried per split',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: AppColors.line),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _featuresPerSplit,
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1 feature')),
                        DropdownMenuItem(value: 2, child: Text('2 features')),
                        DropdownMenuItem(
                          value: 4,
                          child: Text('All 4 features'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        _update(() => _featuresPerSplit = value);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SimSlider(
                  label: 'Dataset noise: ${_noise.toStringAsFixed(2)}',
                  value: _noise,
                  min: 0,
                  max: 0.6,
                  divisions: 12,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: (value) => _update(() {
                    _noise = value;
                  }),
                ),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text(
                      'Bootstrap training samples',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Enables out-of-bag error estimation',
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                    value: _bootstrap,
                    activeTrackColor: AppColors.maroon,
                    onChanged: (value) => _update(() => _bootstrap = value),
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
                      value: formatMl10Percent(trainingAccuracy),
                      caption: 'Voting across $_treeCount trees',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Test accuracy',
                      value: formatMl10Percent(testAccuracy),
                      caption: 'Held-out generated points',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Out-of-bag error',
                      value: oobError == null
                          ? '—'
                          : formatMl10Percent(oobError),
                      caption: oobError == null
                          ? 'Requires bootstrap sampling'
                          : '$_oobAvailableCount training points with OOB votes',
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
                  'Forest decision boundary',
                  'Color shows the forest’s average class probability.',
                ),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 560 / 390,
                  child: CustomPaint(
                    painter: _BoundaryPainter(
                      cells: _boundary,
                      points: _points,
                    ),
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
                  'One tree from the forest',
                  'Tree 1: a bootstrap sample and randomized feature selection.',
                ),
                const SizedBox(height: 8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFAF7),
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: CustomPaint(
                      size: Size(_treeLayout.width, _treeLayout.height),
                      painter: _TreePainter(layout: _treeLayout),
                    ),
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
                  'Test and out-of-bag error',
                  'Each point is the ensemble after adding that many trees.',
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: 560,
                    height: 220,
                    child: CustomPaint(
                      painter: _ErrorChartPainter(
                        curve: _forest.curve,
                        showOob: _bootstrap,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _LegendItem(color: AppColors.maroon, label: 'Test error'),
                    if (_bootstrap)
                      _LegendItem(
                        color: const Color(0xFF3D7191),
                        label: 'OOB error',
                        dashed: true,
                      )
                    else
                      const Text(
                        'OOB error is unavailable without bootstrap sampling.',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Mean decrease in impurity feature importance',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (
                  var index = 0;
                  index < ml10FeatureNames.length;
                  index++
                ) ...[
                  _ImportanceRow(
                    label: ml10FeatureNames[index],
                    value: _forest.importance[index],
                  ),
                  if (index < ml10FeatureNames.length - 1)
                    const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            color: AppColors.tipBg,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Feature importance is a clue, not a causal explanation',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Impurity importance can favor continuous or high-cardinality features and can split importance across correlated features. It describes how a feature was used by these trees, not whether changing it causes the outcome.',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    height: 1.45,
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

Widget _lightCard({required Widget child, Color? color}) => Container(
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: color ?? AppColors.card,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.line),
  ),
  child: child,
);

Widget _sectionHeading(String title, String subtitle) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      title,
      style: const TextStyle(
        color: AppColors.maroonDark,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    const SizedBox(height: 3),
    Text(
      subtitle,
      style: const TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4),
    ),
  ],
);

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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 31,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.maroonDark,
                fontSize: 23,
                fontWeight: FontWeight.w900,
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

class _ImportanceRow extends StatelessWidget {
  final String label;
  final double value;

  const _ImportanceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 72,
        child: Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: value.clamp(0, 1),
            minHeight: 10,
            backgroundColor: const Color(0xFFF3E8E3),
            color: const Color(0xFFA24D64),
          ),
        ),
      ),
      SizedBox(
        width: 48,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            '${(value * 100).toStringAsFixed(1)}%',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    ],
  );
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
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 20,
        child: CustomPaint(
          size: const Size(20, 6),
          painter: _LegendLinePainter(color: color, dashed: dashed),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
    ],
  );
}

class _BoundaryPainter extends CustomPainter {
  final List<Ml10BoundaryCell> cells;
  final List<Ml10Point> points;

  const _BoundaryPainter({required this.cells, required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 560;
    final sy = size.height / 390;
    final plotLeft = 30 * sx;
    final plotTop = 12 * sy;
    final plotWidth = 520 * sx;
    final plotHeight = 350 * sy;

    for (final cell in cells) {
      final paint = Paint()
        ..color = cell.probability >= 0.5
            ? const Color(0xFFE9CBD4).withValues(alpha: 0.9)
            : const Color(0xFFC9DFEA).withValues(alpha: 0.9);
      canvas.drawRect(
        Rect.fromLTWH(
          cell.x * sx,
          cell.y * sy,
          (520 / 28 + 0.4) * sx,
          (350 / 22 + 0.4) * sy,
        ),
        paint,
      );
    }

    canvas.drawRect(
      Rect.fromLTWH(plotLeft, plotTop, plotWidth, plotHeight),
      Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    for (final point in points) {
      final x =
          30 + ((point.x - ml10PlotXMin) / (ml10PlotXMax - ml10PlotXMin)) * 520;
      final y =
          12 + ((ml10PlotYMax - point.y) / (ml10PlotYMax - ml10PlotYMin)) * 350;
      canvas.drawCircle(
        Offset(x * sx, y * sy),
        3.5 * sx,
        Paint()
          ..color = point.label == 0
              ? const Color(0xFF3D7191)
              : const Color(0xFFA24D64),
      );
      canvas.drawCircle(
        Offset(x * sx, y * sy),
        3.5 * sx,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    _drawPlotLabel(
      canvas,
      'Feature x1',
      Offset(550 * sx, 382 * sy),
      align: TextAlign.right,
    );
    _drawPlotLabel(canvas, 'x2', Offset(7 * sx, 20 * sy));
  }

  @override
  bool shouldRepaint(covariant _BoundaryPainter oldDelegate) =>
      oldDelegate.cells != cells || oldDelegate.points != points;
}

class _TreePainter extends CustomPainter {
  final Ml10TreeLayout layout;

  const _TreePainter({required this.layout});

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = const Color(0xFFBCA8A7)
      ..strokeWidth = 1.3;
    for (final edge in layout.edges) {
      canvas.drawLine(
        Offset(edge.x1, edge.y1),
        Offset(edge.x2, edge.y2),
        edgePaint,
      );
    }

    for (final position in layout.nodes) {
      final node = position.node;
      final rect = Rect.fromCenter(
        center: Offset(position.x, position.y),
        width: 84,
        height: 42,
      );
      final isLeaf = node.isLeaf;
      final fillColor = isLeaf
          ? node.probability >= 0.5
                ? const Color(0xFFF4E6EB)
                : const Color(0xFFE5EFF4)
          : const Color(0xFFF4E8E4);
      final strokeColor = isLeaf
          ? node.probability >= 0.5
                ? const Color(0xFFA24D64)
                : const Color(0xFF3D7191)
          : const Color(0xFFA24D64);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(7)),
        Paint()..color = fillColor,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(7)),
        Paint()
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      final firstLine = isLeaf
          ? 'Class ${node.probability >= 0.5 ? 1 : 0}'
          : '${ml10FeatureNames[node.feature ?? 0]} ≤ '
                '${node.threshold?.toStringAsFixed(2)}';
      _drawCenteredText(
        canvas,
        firstLine,
        Offset(position.x, position.y - 5),
        color: const Color(0xFF39252B),
        fontSize: 9,
        fontWeight: FontWeight.w700,
        maxWidth: 78,
      );
      _drawCenteredText(
        canvas,
        'n=${node.sampleCount}',
        Offset(position.x, position.y + 10),
        color: const Color(0xFF806E72),
        fontSize: 8,
        maxWidth: 78,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TreePainter oldDelegate) =>
      oldDelegate.layout != layout;
}

class _ErrorChartPainter extends CustomPainter {
  final List<Ml10ErrorPoint> curve;
  final bool showOob;

  const _ErrorChartPainter({required this.curve, required this.showOob});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 42.0;
    const top = 14.0;
    final plotWidth = size.width - left - 18;
    final plotHeight = size.height - top - 40;
    final maxTrees = math.max(1, curve.length);
    double x(int count) =>
        left + ((count - 1) / math.max(1, maxTrees - 1)) * plotWidth;
    double y(double error) => top + (1 - error) * plotHeight;

    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (final value in [0.0, 0.5, 1.0]) {
      canvas.drawLine(
        Offset(left, y(value)),
        Offset(size.width - 18, y(value)),
        gridPaint,
      );
      _drawPlotLabel(
        canvas,
        '${(value * 100).round()}%',
        Offset(left - 7, y(value) + 3),
        align: TextAlign.right,
      );
    }

    void drawSeries(List<Offset> points, Color color, {bool dashed = false}) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      for (var index = 1; index < points.length; index++) {
        final first = points[index - 1];
        final second = points[index];
        if (!dashed) {
          canvas.drawLine(first, second, paint);
        } else {
          const dash = 6.0;
          const gap = 4.0;
          final delta = second - first;
          final distance = delta.distance;
          var start = 0.0;
          while (start < distance) {
            final end = math.min(start + dash, distance);
            canvas.drawLine(
              first + delta * (start / distance),
              first + delta * (end / distance),
              paint,
            );
            start += dash + gap;
          }
        }
      }
    }

    drawSeries([
      for (final point in curve) Offset(x(point.trees), y(point.test)),
    ], AppColors.maroon);
    if (showOob) {
      drawSeries(
        [
          for (final point in curve)
            if (point.oob != null) Offset(x(point.trees), y(point.oob!)),
        ],
        const Color(0xFF3D7191),
        dashed: true,
      );
    }
    _drawPlotLabel(
      canvas,
      'Trees (1–${math.max(1, curve.length)})',
      Offset(size.width - 18, size.height - 5),
      align: TextAlign.right,
    );
  }

  @override
  bool shouldRepaint(covariant _ErrorChartPainter oldDelegate) =>
      oldDelegate.curve != curve || oldDelegate.showOob != showOob;
}

class _LegendLinePainter extends CustomPainter {
  final Color color;
  final bool dashed;

  const _LegendLinePainter({required this.color, required this.dashed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3;
    if (!dashed) {
      canvas.drawLine(Offset.zero, Offset(size.width, 0), paint);
      return;
    }
    for (var start = 0.0; start < size.width; start += 6) {
      canvas.drawLine(
        Offset(start, 0),
        Offset(math.min(start + 3, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LegendLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dashed != dashed;
}

void _drawPlotLabel(
  Canvas canvas,
  String text,
  Offset position, {
  TextAlign align = TextAlign.left,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(color: AppColors.muted, fontSize: 9),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
  )..layout();
  final offset = align == TextAlign.right
      ? position - Offset(painter.width, painter.height / 2)
      : position - Offset(0, painter.height / 2);
  painter.paint(canvas, offset);
}

void _drawCenteredText(
  Canvas canvas,
  String text,
  Offset center, {
  required Color color,
  required double fontSize,
  required double maxWidth,
  FontWeight fontWeight = FontWeight.normal,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
}
