import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_5_math.dart';

const _pc1Color = Color(0xFFD18B42);
const _pc2Color = Color(0xFF3D7191);
const _dataColor = Color(0xFFA24D64);
const _projectionColor = Color(0x66D18B42);

class Ml5Simulation extends StatefulWidget {
  const Ml5Simulation({super.key});

  @override
  State<Ml5Simulation> createState() => _Ml5SimulationState();
}

class _Ml5SimulationState extends State<Ml5Simulation> {
  double _angle = 30;
  double _spread = 0.35;
  int _count = 100;
  bool _showProjection = true;
  int _sampleSeed = 810;
  List<Ml5Point> _extras = [];

  late List<Ml5Point> _basePoints;
  late List<Ml5Point> _points;
  late Ml5Analysis _analysis;
  late List<Ml5Vector> _projections;
  late double _reconstructionError;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute({bool resetExtras = false}) {
    if (resetExtras) _extras = [];
    _basePoints = makeMl5Cloud(_count, _angle, _spread, 271);
    _points = [..._basePoints, ..._extras];
    _analysis = analyzeMl5Points(_points);
    _projections = projectMl5OntoFirstComponent(_points, _analysis);
    _reconstructionError = calculateMl5ReconstructionError(
      _points,
      _projections,
    );
  }

  void _updateCloud({double? angle, double? spread, int? count}) {
    setState(() {
      if (angle != null) _angle = angle;
      if (spread != null) _spread = spread;
      if (count != null) _count = count;
      _recompute(resetExtras: true);
    });
  }

  void _addSample() {
    setState(() {
      _sampleSeed++;
      _extras = [
        ..._extras,
        ...makeMl5Cloud(
          1,
          _angle,
          _spread,
          _sampleSeed,
          startId: _basePoints.length + _extras.length,
        ),
      ];
      _recompute();
    });
  }

  @override
  Widget build(BuildContext context) {
    final axisLength = math.sqrt(_analysis.eigenvalues[0]) * 2.8;
    final secondLength = math.sqrt(_analysis.eigenvalues[1]) * 2.8;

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
                  'MACHINE LEARNING · ML-5',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Principal Component Analysis',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Rotate and reshape a point cloud, compute its covariance eigenvectors, and see how a lower-dimensional projection trades detail for a compact representation.',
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
                  'PCA controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Cloud angle',
                  value: _angle,
                  min: -90,
                  max: 90,
                  divisions: 36,
                  format: (value) => '${value.round()}°',
                  onChanged: (value) => _updateCloud(angle: value),
                ),
                SimSlider(
                  label: 'Spread ratio',
                  value: _spread,
                  min: 0.2,
                  max: 1,
                  divisions: 16,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: (value) => _updateCloud(spread: value),
                ),
                SimSlider(
                  label: 'Number of points',
                  value: _count.toDouble(),
                  min: 40,
                  max: 200,
                  divisions: 8,
                  format: (value) => value.round().toString(),
                  onChanged: (value) => _updateCloud(count: value.round()),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Show PC1 projection lines',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch.adaptive(
                      value: _showProjection,
                      activeTrackColor: AppColors.maroon,
                      onChanged: (value) =>
                          setState(() => _showProjection = value),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _addSample,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add a new sample'),
                    ),
                    Text(
                      '${_extras.length} new ${_extras.length == 1 ? 'sample' : 'samples'} added to the cloud',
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
                      label: 'PC1 explained variance',
                      value: formatMl5Percent(_analysis.explained[0]),
                      caption: 'Fraction along the largest-variance direction',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'PC2 explained variance',
                      value: formatMl5Percent(_analysis.explained[1]),
                      caption: 'Information retained by the second component',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'PC1 reconstruction error',
                      value: _reconstructionError.toStringAsFixed(3),
                      caption: 'Mean squared distance after projection to PC1',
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
                  'Principal component directions',
                  'Axes pass through the data mean and follow covariance eigenvectors.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 560 / 390,
                  caption:
                      'PC1 keeps ${formatMl5Percent(_analysis.explained[0])} of variance',
                  child: CustomPaint(
                    painter: _PcaPlotPainter(
                      points: _points,
                      projections: _projections,
                      mean: _analysis.mean,
                      first: _analysis.first,
                      second: _analysis.second,
                      axisLength: axisLength,
                      secondLength: secondLength,
                      showProjection: _showProjection,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 10),
                const Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    _LegendItem(color: _pc1Color, label: 'PC1'),
                    _LegendItem(color: _pc2Color, label: 'PC2'),
                    _LegendItem(color: _dataColor, label: 'Samples'),
                    _LegendItem(
                      color: _projectionColor,
                      label: 'Projection',
                      line: true,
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
                  'Covariance matrix',
                  'Eigenvectors of this matrix identify directions of variance.',
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 8) / 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var row = 0; row < 2; row++)
                          for (var column = 0; column < 2; column++)
                            SizedBox(
                              width: width,
                              child: _MatrixCell(
                                value: _analysis.covariance[row][column],
                                row: row,
                                column: column,
                              ),
                            ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                _EigenvectorRow(
                  symbol: 'λ₁',
                  value: _analysis.eigenvalues[0],
                  direction: _analysis.first,
                  color: _pc1Color,
                ),
                const SizedBox(height: 6),
                _EigenvectorRow(
                  symbol: 'λ₂',
                  value: _analysis.eigenvalues[1],
                  direction: _analysis.second,
                  color: _pc2Color,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tipBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Projection loses information',
                        style: TextStyle(
                          color: AppColors.maroonDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Keeping only PC1 discards the PC2 component. The reconstruction error is the average squared residual from that one-dimensional axis.',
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
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(11),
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

class _MatrixCell extends StatelessWidget {
  final double value;
  final int row;
  final int column;

  const _MatrixCell({
    required this.value,
    required this.row,
    required this.column,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Text(
            'Σ${row + 1}${column + 1}',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value.toStringAsFixed(3),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EigenvectorRow extends StatelessWidget {
  final String symbol;
  final double value;
  final Ml5Vector direction;
  final Color color;

  const _EigenvectorRow({
    required this.symbol,
    required this.value,
    required this.direction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '$symbol:',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          '${value.toStringAsFixed(3)} · direction (${direction.x.toStringAsFixed(2)}, ${direction.y.toStringAsFixed(2)})',
          style: const TextStyle(color: AppColors.ink, fontSize: 11),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool line;

  const _LegendItem({
    required this.color,
    required this.label,
    this.line = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: line ? 15 : 9,
          height: line ? 2 : 9,
          decoration: BoxDecoration(
            color: color,
            shape: line ? BoxShape.rectangle : BoxShape.circle,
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

class _PcaPlotPainter extends CustomPainter {
  final List<Ml5Point> points;
  final List<Ml5Vector> projections;
  final Ml5Vector mean;
  final Ml5Vector first;
  final Ml5Vector second;
  final double axisLength;
  final double secondLength;
  final bool showProjection;

  const _PcaPlotPainter({
    required this.points,
    required this.projections,
    required this.mean,
    required this.first,
    required this.second,
    required this.axisLength,
    required this.secondLength,
    required this.showProjection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0;
    const right = 30.0;
    const top = 18.0;
    const bottom = 40.0;
    final plotWidth = math.max(0, size.width - left - right).toDouble();
    final plotHeight = math.max(0, size.height - top - bottom).toDouble();
    double toX(double value) => left + ((value + 4.2) / 8.4) * plotWidth;
    double toY(double value) => top + ((4.2 - value) / 8.4) * plotHeight;
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final labelStyle = const TextStyle(color: Colors.white60, fontSize: 9);

    for (final tick in [-2, 0, 2]) {
      final x = toX(tick.toDouble());
      final y = toY(tick.toDouble());
      canvas.drawLine(Offset(x, top), Offset(x, top + plotHeight), grid);
      canvas.drawLine(Offset(left, y), Offset(left + plotWidth, y), grid);
      _drawText(canvas, '$tick', Offset(x, size.height - 25), labelStyle);
    }

    if (showProjection) {
      final interval = math.max(1, (points.length / 70).ceil()).toInt();
      for (var index = 0; index < points.length; index += interval) {
        final point = points[index];
        final projected = projections[index];
        canvas.drawLine(
          Offset(toX(point.x), toY(point.y)),
          Offset(toX(projected.x), toY(projected.y)),
          Paint()
            ..color = _projectionColor
            ..strokeWidth = 1,
        );
        canvas.drawCircle(
          Offset(toX(projected.x), toY(projected.y)),
          2,
          Paint()..color = _pc1Color,
        );
      }
    }

    void drawAxis(Ml5Vector vector, double length, Color color, double width) {
      canvas.drawLine(
        Offset(
          toX(mean.x - length * vector.x),
          toY(mean.y - length * vector.y),
        ),
        Offset(
          toX(mean.x + length * vector.x),
          toY(mean.y + length * vector.y),
        ),
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    drawAxis(first, axisLength, _pc1Color, 3);
    drawAxis(second, secondLength, _pc2Color, 2);
    for (final point in points) {
      canvas.drawCircle(
        Offset(toX(point.x), toY(point.y)),
        3.2,
        Paint()..color = _dataColor,
      );
    }
    canvas.drawCircle(
      Offset(toX(mean.x), toY(mean.y)),
      5,
      Paint()..color = AppColors.cream,
    );
    canvas.drawCircle(
      Offset(toX(mean.x), toY(mean.y)),
      5,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawText(canvas, 'PC1', Offset(size.width - 39, 12), labelStyle);
    _drawText(canvas, 'PC2', Offset(size.width - 39, 26), labelStyle);
    _drawText(
      canvas,
      'Feature 1',
      Offset(size.width - 58, size.height - 25),
      labelStyle,
    );
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _PcaPlotPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.projections != projections ||
        oldDelegate.showProjection != showProjection ||
        oldDelegate.mean != mean ||
        oldDelegate.first != first ||
        oldDelegate.second != second;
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
