import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_2_math.dart';

const _classColors = [Color(0xFF3D7191), Color(0xFFA24D64)];
const _xMin = -2.2;
const _xMax = 2.7;
const _yMin = -1.8;
const _yMax = 1.8;

enum _Ml2PointMode { query, class0, class1 }

class Ml2Simulation extends StatefulWidget {
  const Ml2Simulation({super.key});

  @override
  State<Ml2Simulation> createState() => _Ml2SimulationState();
}

class _Ml2SimulationState extends State<Ml2Simulation> {
  late final List<Ml2Point> _allPoints = makeMl2Dataset();
  late final Ml2Split _split = splitMl2Data(_allPoints);
  final List<Ml2Point> _manualPoints = [];
  final GlobalKey _plotKey = GlobalKey();

  int _k = 5;
  Ml2DistanceMetric _metric = Ml2DistanceMetric.euclidean;
  Ml2VotingMethod _voting = Ml2VotingMethod.equal;
  bool _scaling = false;
  _Ml2PointMode _mode = _Ml2PointMode.query;
  Ml2Query _query = const Ml2Query(x: 0.1, y: 0.15);
  bool _draggingQuery = false;

  List<Ml2Point> get _training => [..._split.train, ..._manualPoints];

  Ml2Prediction get _prediction => classifyMl2(
    training: _training,
    query: _query,
    k: _k,
    metric: _metric,
    voting: _voting,
    scaling: _scaling,
  );

  List<Ml2KAccuracy> get _accuracyScores => ml2AccuracyByK(
    training: _training,
    testing: _split.test,
    metric: _metric,
    voting: _voting,
    scaling: _scaling,
  );

  void _onPlotDown(Offset localPosition) {
    final point = _toDataPoint(localPosition);
    if (point == null) return;

    setState(() {
      if (_mode == _Ml2PointMode.query) {
        _query = point;
        _draggingQuery = true;
      } else {
        _manualPoints.add(
          Ml2Point(
            id: 10000 + _manualPoints.length,
            x: point.x,
            y: point.y,
            label: _mode == _Ml2PointMode.class0 ? 0 : 1,
          ),
        );
      }
    });
  }

  void _onPlotMove(Offset localPosition) {
    if (!_draggingQuery || _mode != _Ml2PointMode.query) return;
    final point = _toDataPoint(localPosition);
    if (point == null) return;
    setState(() => _query = point);
  }

  void _onPlotUp() {
    if (_draggingQuery) setState(() => _draggingQuery = false);
  }

  Ml2Query? _toDataPoint(Offset localPosition) {
    final renderObject = _plotKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final size = renderObject.size;
    final xProgress =
        ((localPosition.dx - size.width * 30 / 560) / (size.width * 520 / 560))
            .clamp(0.0, 1.0)
            .toDouble();
    final yProgress =
        ((localPosition.dy - size.height * 12 / 390) /
                (size.height * 350 / 390))
            .clamp(0.0, 1.0)
            .toDouble();
    return Ml2Query(
      x: _xMin + xProgress * (_xMax - _xMin),
      y: _yMax - yProgress * (_yMax - _yMin),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prediction = _prediction;
    final training = _training;
    final neighborIds = prediction.neighbors.map((point) => point.id).toSet();
    final scores = _accuracyScores;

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
                  'MACHINE LEARNING · ML-2',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'K-Nearest Neighbors',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Classify a query from nearby labeled examples. Change k, distance, voting, or scaling and watch its neighborhood and decision regions respond.',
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
                  'KNN controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Neighbors (k): $_k',
                  value: _k.toDouble(),
                  min: 1,
                  max: 15,
                  divisions: 14,
                  format: (value) => value.round().toString(),
                  onChanged: (value) => setState(() => _k = value.round()),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Distance metric',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml2DistanceMetric>(
                  value: _metric,
                  items: const [
                    (
                      Ml2DistanceMetric.euclidean,
                      'Euclidean',
                      Color(0xFF3D7191),
                    ),
                    (
                      Ml2DistanceMetric.manhattan,
                      'Manhattan',
                      Color(0xFFA24D64),
                    ),
                  ],
                  onChanged: (value) => setState(() => _metric = value),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Voting method',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml2VotingMethod>(
                  value: _voting,
                  items: const [
                    (Ml2VotingMethod.equal, 'Equal votes', null),
                    (Ml2VotingMethod.distance, 'Distance weighted', null),
                  ],
                  onChanged: (value) => setState(() => _voting = value),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Standardize each feature',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Use training-set mean and standard deviation',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _scaling,
                      activeThumbColor: AppColors.maroon,
                      onChanged: (value) => setState(() => _scaling = value),
                    ),
                  ],
                ),
                const Divider(height: 12),
                const Text(
                  'Point interaction mode',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<_Ml2PointMode>(
                  value: _mode,
                  items: [
                    (_Ml2PointMode.query, 'Move query point', null),
                    (_Ml2PointMode.class0, 'Draw Class 0', _classColors[0]),
                    (_Ml2PointMode.class1, 'Draw Class 1', _classColors[1]),
                  ],
                  onChanged: (value) => setState(() {
                    _mode = value;
                    _draggingQuery = false;
                  }),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Drawn samples: ${_manualPoints.length}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _manualPoints.isEmpty
                          ? null
                          : () => setState(_manualPoints.clear),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Clear drawn points'),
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
                      label: 'Predicted class',
                      value: 'Class ${prediction.label}',
                      caption:
                          'From ${prediction.neighbors.length} nearest examples',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Query point',
                      value:
                          '(${_query.x.toStringAsFixed(2)}, ${_query.y.toStringAsFixed(2)})',
                      caption: 'Drag it on the decision-region plot',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Test accuracy',
                      value: formatMl2Percent(
                        ml2Accuracy(
                          training: training,
                          testing: _split.test,
                          k: _k,
                          metric: _metric,
                          voting: _voting,
                          scaling: _scaling,
                        ),
                      ),
                      caption: '${_split.test.length} held-out examples',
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
                  'Decision regions & neighbors',
                  'Tap to add a labeled point, or drag the query to classify it.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 560 / 390,
                  caption: 'Two-moons dataset · 68 train / 22 test',
                  child: SimTouch(
                    key: _plotKey,
                    onDown: _onPlotDown,
                    onMove: _onPlotMove,
                    onUp: _onPlotUp,
                    child: CustomPaint(
                      painter: _KnnPlotPainter(
                        training: training,
                        testing: _split.test,
                        query: _query,
                        k: _k,
                        metric: _metric,
                        voting: _voting,
                        scaling: _scaling,
                        neighborIds: neighborIds,
                      ),
                      child: const SizedBox.expand(),
                    ),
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
                      color: Colors.white,
                      label: 'Test points',
                      outlined: true,
                    ),
                    _LegendItem(
                      color: AppColors.maroonDark,
                      label: 'k neighbors',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Euclidean distance uses straight-line length; Manhattan distance sums horizontal and vertical steps. Feature scaling gives each coordinate unit variance before measuring distance.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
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
                _sectionHeading(
                  'Accuracy across k',
                  'All values use the same fixed train/test split.',
                ),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 2.05,
                  child: CustomPaint(
                    painter: _KAccuracyPainter(values: scores),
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tipBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Small k makes a flexible boundary that can react to individual samples. Larger k smooths the boundary but may miss local structure. Choose using validation data, not the held-out test set.',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 11,
                      height: 1.5,
                    ),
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

class _KnnPlotPainter extends CustomPainter {
  final List<Ml2Point> training;
  final List<Ml2Point> testing;
  final Ml2Query query;
  final int k;
  final Ml2DistanceMetric metric;
  final Ml2VotingMethod voting;
  final bool scaling;
  final Set<int> neighborIds;

  const _KnnPlotPainter({
    required this.training,
    required this.testing,
    required this.query,
    required this.k,
    required this.metric,
    required this.voting,
    required this.scaling,
    required this.neighborIds,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final left = size.width * 30 / 560;
    final top = size.height * 12 / 390;
    final plotWidth = size.width * 520 / 560;
    final plotHeight = size.height * 350 / 390;
    final plotRect = Rect.fromLTWH(left, top, plotWidth, plotHeight);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFDFC),
    );
    canvas.save();
    canvas.clipRect(plotRect);
    const columns = 34;
    const rows = 26;
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final point = Ml2Query(
          x: _xMin + (column + 0.5) / columns * (_xMax - _xMin),
          y: _yMax - (row + 0.5) / rows * (_yMax - _yMin),
        );
        final label = classifyMl2(
          training: training,
          query: point,
          k: k,
          metric: metric,
          voting: voting,
          scaling: scaling,
        ).label;
        canvas.drawRect(
          Rect.fromLTWH(
            left + column * plotWidth / columns,
            top + row * plotHeight / rows,
            plotWidth / columns + 0.4,
            plotHeight / rows + 0.4,
          ),
          Paint()..color = _classColors[label].withValues(alpha: 0.13),
        );
      }
    }

    final gridPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    for (final value in [-2.0, -1.0, 0.0, 1.0, 2.0]) {
      final x = left + (value - _xMin) / (_xMax - _xMin) * plotWidth;
      final y = top + (_yMax - value) / (_yMax - _yMin) * plotHeight;
      canvas.drawLine(Offset(x, top), Offset(x, top + plotHeight), gridPaint);
      canvas.drawLine(Offset(left, y), Offset(left + plotWidth, y), gridPaint);
    }

    Offset toCanvas(Ml2Point point) => Offset(
      left + (point.x - _xMin) / (_xMax - _xMin) * plotWidth,
      top + (_yMax - point.y) / (_yMax - _yMin) * plotHeight,
    );
    for (final point in training) {
      final isNeighbor = neighborIds.contains(point.id);
      final center = toCanvas(point);
      canvas.drawCircle(
        center,
        isNeighbor ? 6 : 4,
        Paint()..color = _classColors[point.label],
      );
      canvas.drawCircle(
        center,
        isNeighbor ? 6 : 4,
        Paint()
          ..color = isNeighbor ? AppColors.ink : Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = isNeighbor ? 2 : 1,
      );
    }
    for (final point in testing) {
      final center = toCanvas(point);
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

    final queryCenter = Offset(
      left + (query.x - _xMin) / (_xMax - _xMin) * plotWidth,
      top + (_yMax - query.y) / (_yMax - _yMin) * plotHeight,
    );
    canvas.drawCircle(queryCenter, 8, Paint()..color = Colors.white);
    canvas.drawCircle(
      queryCenter,
      8,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.restore();

    canvas.drawRect(
      plotRect,
      Paint()
        ..color = const Color(0xFFBCA8A7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    _paintText(
      canvas,
      'Feature x1',
      Offset(size.width - 8, size.height - 14),
      color: AppColors.muted,
      fontSize: 9,
      rightAligned: true,
    );
    _paintText(
      canvas,
      'x2',
      Offset(5, top + 2),
      color: AppColors.muted,
      fontSize: 9,
    );
  }

  @override
  bool shouldRepaint(_KnnPlotPainter oldDelegate) =>
      oldDelegate.training != training ||
      oldDelegate.testing != testing ||
      oldDelegate.query != query ||
      oldDelegate.k != k ||
      oldDelegate.metric != metric ||
      oldDelegate.voting != voting ||
      oldDelegate.scaling != scaling ||
      oldDelegate.neighborIds != neighborIds;
}

class _KAccuracyPainter extends CustomPainter {
  final List<Ml2KAccuracy> values;

  const _KAccuracyPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const right = 10.0;
    const top = 10.0;
    const bottom = 25.0;
    final plotWidth = size.width - left - right;
    final plotHeight = size.height - top - bottom;
    double x(int k) => left + (k - 1) / 14 * plotWidth;
    double y(double value) => top + (1 - value) * plotHeight;

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (final value in [0.0, 0.5, 1.0]) {
      final lineY = y(value);
      canvas.drawLine(
        Offset(left, lineY),
        Offset(size.width - right, lineY),
        grid,
      );
      _paintText(
        canvas,
        '${(value * 100).round()}%',
        Offset(left - 6, lineY - 5),
        color: AppColors.muted,
        fontSize: 9,
        rightAligned: true,
      );
    }
    for (final value in [1, 5, 10, 15]) {
      final lineX = x(value);
      canvas.drawLine(
        Offset(lineX, top),
        Offset(lineX, size.height - bottom),
        grid,
      );
      _paintText(
        canvas,
        '$value',
        Offset(lineX, size.height - 17),
        color: AppColors.muted,
        fontSize: 9,
        centered: true,
      );
    }

    void drawLine(double Function(Ml2KAccuracy) read, Color color) {
      if (values.isEmpty) return;
      final points = [
        for (final value in values) Offset(x(value.k), y(read(value))),
      ];
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      for (final point in points) {
        canvas.drawCircle(point, 2.8, Paint()..color = color);
      }
    }

    drawLine((value) => value.train, AppColors.maroon);
    drawLine((value) => value.test, const Color(0xFF3D7191));
  }

  @override
  bool shouldRepaint(_KAccuracyPainter oldDelegate) =>
      oldDelegate.values != values;
}

void _paintText(
  Canvas canvas,
  String text,
  Offset position, {
  required Color color,
  required double fontSize,
  bool centered = false,
  bool rightAligned = false,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final offset = centered
      ? Offset(position.dx - painter.width / 2, position.dy)
      : rightAligned
      ? Offset(position.dx - painter.width, position.dy)
      : position;
  painter.paint(canvas, offset);
}
