import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_7_math.dart';

const _normalColor = Color(0xFF3D7191);
const _anomalyColor = Color(0xFFD18B42);
const _detectedColor = Color(0xFF9B2939);

class Ml7Simulation extends StatefulWidget {
  const Ml7Simulation({super.key});

  @override
  State<Ml7Simulation> createState() => _Ml7SimulationState();
}

class _Ml7SimulationState extends State<Ml7Simulation> {
  Ml7Method _method = Ml7Method.isolation;
  double _contamination = 10;
  double _threshold = 2.5;
  int _datasetVersion = 0;
  List<Ml7Point> _manualAnomalies = [];

  late List<Ml7Point> _points;
  late List<double> _isolationScores;
  late List<double> _statisticalScores;
  late List<Ml7ScoredPoint> _results;
  late Ml7Rates _rates;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    final generated = makeMl7Data(
      contamination: _contamination,
      version: _datasetVersion,
    );
    _points = [
      ...generated,
      for (var index = 0; index < _manualAnomalies.length; index++)
        Ml7Point(
          id: generated.length + index,
          x: _manualAnomalies[index].x,
          y: _manualAnomalies[index].y,
          anomaly: true,
        ),
    ];
    _isolationScores = calculateMl7IsolationScores(
      _points,
      version: _datasetVersion,
    );
    _statisticalScores = calculateMl7StatisticalScores(_points);
    _updateResults();
  }

  void _updateResults() {
    final scores = _method == Ml7Method.isolation
        ? _isolationScores
        : _statisticalScores;
    _results = evaluateMl7Points(
      _points,
      scores,
      _method,
      _contamination,
      _threshold,
    );
    _rates = calculateMl7Rates(_results);
  }

  void _setMethod(Ml7Method value) {
    setState(() {
      _method = value;
      _updateResults();
    });
  }

  void _setContamination(double value) {
    setState(() {
      _contamination = value;
      _recompute();
    });
  }

  void _setThreshold(double value) {
    setState(() {
      _threshold = value;
      _updateResults();
    });
  }

  void _regenerate() {
    setState(() {
      _datasetVersion++;
      _manualAnomalies = [];
      _recompute();
    });
  }

  void _addManualAnomaly(Offset position, Size size) {
    final point = mapMl7PlotTap(
      dx: position.dx,
      dy: position.dy,
      width: size.width,
      height: size.height,
      id: _points.length,
    );
    if (point == null) return;
    setState(() {
      _manualAnomalies = [
        ..._manualAnomalies,
        Ml7Point(
          id: _manualAnomalies.length,
          x: point.x,
          y: point.y,
          anomaly: true,
        ),
      ];
      _recompute();
    });
  }

  int get _detectedCount => _results.where((point) => point.detected).length;
  int get _knownAnomalyCount => _results.where((point) => point.anomaly).length;

  @override
  Widget build(BuildContext context) {
    final topScores = highestMl7Scores(_results);
    final maximumScore = topScores.fold<double>(
      1e-12,
      (maximum, point) => math.max(maximum, point.score).toDouble(),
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
                  'MACHINE LEARNING · ML-7',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Anomaly Detection',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Compare a robust statistical rule with Isolation Forest. The injected anomaly labels are known, so precision and recall can be measured.',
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
                  'Detection controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Detection method',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml7Method>(
                  value: _method,
                  items: const [
                    (
                      Ml7Method.statistical,
                      'Statistical rule · robust z-score',
                      Color(0xFF3D7191),
                    ),
                    (
                      Ml7Method.isolation,
                      'Isolation Forest',
                      Color(0xFFA24D64),
                    ),
                  ],
                  onChanged: _setMethod,
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Contamination',
                  value: _contamination,
                  min: 5,
                  max: 25,
                  divisions: 20,
                  format: (value) => '${value.round()}%',
                  onChanged: _setContamination,
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'Sets injected anomaly share and Isolation Forest flag count.',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                ),
                SimSlider(
                  label: 'Statistical threshold',
                  value: _threshold,
                  min: 1.5,
                  max: 4,
                  divisions: 25,
                  format: (value) => '${value.toStringAsFixed(1)} z',
                  onChanged: _setThreshold,
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Text(
                    'Used by the statistical rule; Isolation Forest ranks by contamination.',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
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
                      label: 'Detected',
                      value: '$_detectedCount / ${_points.length}',
                      caption: _method == Ml7Method.isolation
                          ? 'Highest anomaly scores'
                          : 'Above robust z threshold',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Precision',
                      value: formatMl7Percent(_rates.precision),
                      caption:
                          '${_rates.truePositive} true · ${_rates.falsePositive} false alarms',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Recall',
                      value: formatMl7Percent(_rates.recall),
                      caption:
                          '${_rates.truePositive} found · ${_rates.falseNegative} missed',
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          width: math
                              .max(180, constraints.maxWidth - 110)
                              .toDouble(),
                          child: _sectionHeading(
                            _method == Ml7Method.isolation
                                ? 'Isolation Forest'
                                : 'Robust statistical rule',
                            'Tap inside the plot to inject a labeled anomaly.',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _regenerate,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Regenerate'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 380 / 270,
                  caption: '$_knownAnomalyCount injected anomalies',
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) =>
                            _addManualAnomaly(details.localPosition, size),
                        child: CustomPaint(
                          size: size,
                          painter: _AnomalyPlotPainter(points: _results),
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
                    _LegendItem(color: _normalColor, label: 'Normal'),
                    _LegendItem(
                      color: _anomalyColor,
                      label: 'Injected anomaly',
                    ),
                    _LegendItem(
                      color: _detectedColor,
                      label: 'Detected · red ring',
                      ring: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _method == Ml7Method.isolation
                      ? 'Random trees split one feature at a time. Points isolated in fewer splits get higher anomaly scores; contamination sets how many are flagged.'
                      : 'Each feature is centered at its median and scaled by 1.4826 × MAD. A point is flagged when either robust z-score exceeds ${_threshold.toStringAsFixed(1)}.',
                  style: const TextStyle(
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
                  'Highest anomaly scores',
                  'Scores come from the selected detection method.',
                ),
                const SizedBox(height: 10),
                for (final point in topScores)
                  _ScoreRow(point: point, maximumScore: maximumScore),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Injected labels: $_knownAnomalyCount',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      'Flagged: $_detectedCount',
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
      constraints: const BoxConstraints(minHeight: 100),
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
            width: double.infinity,
            height: 24,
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

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool ring;

  const _LegendItem({
    required this.color,
    required this.label,
    this.ring = false,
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
            color: ring ? Colors.transparent : color,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: ring ? 2 : 1),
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

class _ScoreRow extends StatelessWidget {
  final Ml7ScoredPoint point;
  final double maximumScore;

  const _ScoreRow({required this.point, required this.maximumScore});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 152,
            child: Text(
              '#${point.id + 1} · ${point.anomaly ? 'injected' : 'normal'}${point.detected ? ' · flagged' : ''}',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (point.score / maximumScore).clamp(0, 1),
                minHeight: 8,
                color: point.anomaly ? _anomalyColor : _normalColor,
                backgroundColor: AppColors.line,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 38,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                point.score.toStringAsFixed(2),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnomalyPlotPainter extends CustomPainter {
  final List<Ml7ScoredPoint> points;

  const _AnomalyPlotPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    const plotLeft = 30.0;
    const plotTop = 16.0;
    const plotWidth = 320.0;
    const plotHeight = 224.0;
    const domainMin = -4.4;
    const domainMax = 4.4;
    double toX(double value) =>
        plotLeft + (value - domainMin) / (domainMax - domainMin) * plotWidth;
    double toY(double value) =>
        plotTop + (domainMax - value) / (domainMax - domainMin) * plotHeight;
    final actualPlotWidth = size.width * plotWidth / 380;
    final actualPlotHeight = size.height * plotHeight / 270;
    final left = size.width * plotLeft / 380;
    final top = size.height * plotTop / 270;
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    final frame = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(
      Rect.fromLTWH(left, top, actualPlotWidth, actualPlotHeight),
      frame,
    );
    for (final fraction in [0.0, 0.5, 1.0]) {
      final x = left + fraction * actualPlotWidth;
      final y = top + fraction * actualPlotHeight;
      canvas.drawLine(Offset(x, top), Offset(x, top + actualPlotHeight), grid);
      canvas.drawLine(Offset(left, y), Offset(left + actualPlotWidth, y), grid);
    }

    for (final point in points) {
      final cx = size.width * toX(point.x) / 380;
      final cy = size.height * toY(point.y) / 270;
      if (point.detected) {
        canvas.drawCircle(
          Offset(cx, cy),
          7,
          Paint()
            ..color = _detectedColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      canvas.drawCircle(
        Offset(cx, cy),
        4,
        Paint()..color = point.anomaly ? _anomalyColor : _normalColor,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        4,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = point.detected ? 1 : 0.7,
      );
    }
    _drawText(
      canvas,
      'x₁',
      Offset(left + actualPlotWidth - 15, top + actualPlotHeight + 4),
    );
    _drawText(canvas, 'x₂', Offset(5, top - 8));
  }

  void _drawText(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white70, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _AnomalyPlotPainter oldDelegate) =>
      oldDelegate.points != points;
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
