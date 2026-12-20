import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_3_math.dart';

const _clusterColors = [
  Color(0xFF74243A),
  Color(0xFF3D7191),
  Color(0xFFD18B42),
  Color(0xFF4D8B72),
  Color(0xFF8057A2),
  Color(0xFFAC5362),
];

class Ml3Simulation extends StatefulWidget {
  const Ml3Simulation({super.key});

  @override
  State<Ml3Simulation> createState() => _Ml3SimulationState();
}

class _Ml3SimulationState extends State<Ml3Simulation> {
  Ml3DatasetKind _dataset = Ml3DatasetKind.blobs;
  int _k = 3;
  Ml3Initialization _initialization = Ml3Initialization.kMeansPlusPlus;
  int _step = 0;

  late List<Ml3Point> _points;
  late List<Ml3Snapshot> _history;
  late List<double> _elbowInertias;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    _points = makeMl3Points(kind: _dataset);
    _history = runMl3KMeans(_points, _k, _initialization);
    _elbowInertias = calculateMl3ElbowInertias(_points, _initialization);
    _step = 0;
  }

  int get _visibleStep =>
      _step < _history.length - 1 ? _step : _history.length - 1;
  Ml3Snapshot get _current => _history[_visibleStep];

  void _selectDataset(Ml3DatasetKind? dataset) {
    if (dataset == null) return;
    setState(() {
      _dataset = dataset;
      _recompute();
    });
  }

  void _selectK(double value) {
    setState(() {
      _k = value.round();
      _recompute();
    });
  }

  void _selectInitialization(Ml3Initialization value) {
    setState(() {
      _initialization = value;
      _recompute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final visibleStep = _visibleStep;
    final current = _current;
    final maxInertia = _history.fold<double>(
      1,
      (maximum, snapshot) =>
          snapshot.inertia > maximum ? snapshot.inertia : maximum,
    );
    final maxElbow = _elbowInertias.fold<double>(
      1e-8,
      (maximum, value) => value > maximum ? value : maximum,
    );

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
                  'MACHINE LEARNING · ML-3',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'K-Means Clustering',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Assign each point to its closest centroid, then move each centroid to its cluster mean. Step through the updates and compare the objective across k.',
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
                  'K-means controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Dataset',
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
                    child: DropdownButton<Ml3DatasetKind>(
                      isExpanded: true,
                      value: _dataset,
                      items: const [
                        DropdownMenuItem(
                          value: Ml3DatasetKind.blobs,
                          child: Text('Three compact blobs'),
                        ),
                        DropdownMenuItem(
                          value: Ml3DatasetKind.unequal,
                          child: Text('Unequal-sized clusters'),
                        ),
                        DropdownMenuItem(
                          value: Ml3DatasetKind.moons,
                          child: Text('Two moons'),
                        ),
                      ],
                      onChanged: _selectDataset,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Number of clusters: $_k',
                  value: _k.toDouble(),
                  min: 2,
                  max: 6,
                  divisions: 4,
                  format: (value) => value.round().toString(),
                  onChanged: _selectK,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Initialization',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml3Initialization>(
                  value: _initialization,
                  items: const [
                    (
                      Ml3Initialization.random,
                      'Random data points',
                      Color(0xFF3D7191),
                    ),
                    (
                      Ml3Initialization.kMeansPlusPlus,
                      'K-means++',
                      Color(0xFF74243A),
                    ),
                  ],
                  onChanged: _selectInitialization,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: visibleStep >= _history.length - 1
                          ? null
                          : () => setState(() => _step = visibleStep + 1),
                      icon: const Icon(Icons.skip_next_rounded),
                      label: const Text('Step algorithm'),
                    ),
                    FilledButton.icon(
                      onPressed: () =>
                          setState(() => _step = _history.length - 1),
                      icon: const Icon(Icons.fast_forward_rounded),
                      label: const Text('Run to convergence'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _step = 0),
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Reset initialization'),
                    ),
                    Text(
                      'Iteration $visibleStep / ${_history.length - 1}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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
                      label: 'Current inertia',
                      value: current.inertia.toStringAsFixed(2),
                      caption: 'Sum of squared distances to centroids',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Silhouette score',
                      value: calculateMl3Silhouette(
                        _points,
                        current,
                      ).toStringAsFixed(3),
                      caption: 'Higher indicates tighter, separated groups',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Converged in',
                      value: '${_history.length - 1} steps',
                      caption: 'For this initialization and dataset',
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
                  'Assignments and centroids',
                  'Cluster colors and centroid locations update at each step.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 560 / 390,
                  caption: 'Cluster memberships at iteration $visibleStep',
                  child: CustomPaint(
                    painter: _ClusterPlotPainter(
                      points: _points,
                      snapshot: current,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    for (
                      var cluster = 0;
                      cluster < current.centroids.length;
                      cluster++
                    )
                      _LegendItem(
                        color: _clusterColors[cluster % _clusterColors.length],
                        label: 'Cluster ${cluster + 1}',
                      ),
                    const _LegendItem(
                      color: AppColors.ink,
                      label: 'Centroid',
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
                  'Inertia over iterations',
                  'Lower inertia means points are closer to their assigned centroids.',
                ),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 500 / 190,
                  child: CustomPaint(
                    painter: _LineChartPainter(
                      values: [for (final item in _history) item.inertia],
                      maxValue: maxInertia,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _sectionHeading(
                  'Elbow analysis',
                  'Compare final inertia for each cluster count.',
                ),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 500 / 190,
                  child: CustomPaint(
                    painter: _LineChartPainter(
                      values: _elbowInertias,
                      maxValue: maxElbow,
                    ),
                  ),
                ),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Number of clusters k (1-8)',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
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
                  'When the shape is not a blob',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'K-Means assigns straight-line Voronoi regions around centroids. On two-moons data, the curved groups do not match that assumption, so clusters can cut across each moon even after the algorithm converges.',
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

class _ClusterPlotPainter extends CustomPainter {
  final List<Ml3Point> points;
  final Ml3Snapshot snapshot;

  const _ClusterPlotPainter({required this.points, required this.snapshot});

  @override
  void paint(Canvas canvas, Size size) {
    final left = size.width * 22 / 560;
    final top = size.height * 12 / 390;
    final plotWidth = size.width * 520 / 560;
    final plotHeight = size.height * 350 / 390;
    final plotRect = Rect.fromLTWH(left, top, plotWidth, plotHeight);

    canvas.drawRect(plotRect, Paint()..color = const Color(0xFFFFFAF7));
    canvas.save();
    canvas.clipRect(plotRect);
    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      final center = Offset(
        left + (point.x + 2.4) / 4.8 * plotWidth,
        top + (2.2 - point.y) / 4.4 * plotHeight,
      );
      final color =
          _clusterColors[snapshot.assignments[index] % _clusterColors.length];
      canvas.drawCircle(
        center,
        4,
        Paint()..color = color.withValues(alpha: 0.74),
      );
    }

    for (var index = 0; index < snapshot.centroids.length; index++) {
      final centroid = snapshot.centroids[index];
      final center = Offset(
        left + (centroid.x + 2.4) / 4.8 * plotWidth,
        top + (2.2 - centroid.y) / 4.4 * plotHeight,
      );
      final color = _clusterColors[index % _clusterColors.length];
      canvas.drawCircle(center, 12, Paint()..color = Colors.white);
      canvas.drawCircle(
        center,
        12,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      final cross = Paint()
        ..color = color
        ..strokeWidth = 2;
      canvas.drawLine(
        center - const Offset(6, 0),
        center + const Offset(6, 0),
        cross,
      );
      canvas.drawLine(
        center - const Offset(0, 6),
        center + const Offset(0, 6),
        cross,
      );
    }
    canvas.restore();
    canvas.drawRect(
      plotRect,
      Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    _drawCanvasText(
      canvas,
      'Feature x1',
      Offset(size.width - 8, size.height - 14),
      color: AppColors.muted,
      fontSize: 9,
      rightAligned: true,
    );
    _drawCanvasText(
      canvas,
      'x2',
      Offset(4, top + 2),
      color: AppColors.muted,
      fontSize: 9,
    );
  }

  @override
  bool shouldRepaint(_ClusterPlotPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.snapshot != snapshot;
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final double maxValue;

  const _LineChartPainter({required this.values, required this.maxValue});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const right = 14.0;
    const top = 14.0;
    const bottom = 32.0;
    final plotWidth = size.width - left - right;
    final plotHeight = size.height - top - bottom;
    final safeMax = maxValue < 1e-8 ? 1e-8 : maxValue;
    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = top + fraction * plotHeight;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), grid);
    }
    for (var index = 0; index < values.length; index++) {
      final x =
          left +
          (values.length < 2 ? 0 : index / (values.length - 1) * plotWidth);
      canvas.drawLine(Offset(x, top), Offset(x, top + plotHeight), grid);
    }
    if (values.isEmpty) return;

    final points = [
      for (var index = 0; index < values.length; index++)
        Offset(
          left +
              (values.length < 2 ? 0 : index / (values.length - 1) * plotWidth),
          top + (1 - values[index] / safeMax) * plotHeight,
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.maroon
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3, Paint()..color = AppColors.maroonLight);
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.maxValue != maxValue;
}

void _drawCanvasText(
  Canvas canvas,
  String text,
  Offset position, {
  required Color color,
  required double fontSize,
  bool rightAligned = false,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: fontSize),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(
    canvas,
    rightAligned ? Offset(position.dx - painter.width, position.dy) : position,
  );
}
