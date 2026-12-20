import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_9_math.dart';

const _classColors = [Color(0xFF3D7191), Color(0xFFA24D64)];
const _regionColors = [Color(0xFFE4EDF3), Color(0xFFF1E1E6)];
const _marginColor = Color(0xFF8A765F);

class Ml9Simulation extends StatefulWidget {
  const Ml9Simulation({super.key});

  @override
  State<Ml9Simulation> createState() => _Ml9SimulationState();
}

class _Ml9SimulationState extends State<Ml9Simulation> {
  Ml9Dataset _dataset = Ml9Dataset.separable;
  Ml9Kernel _kernel = Ml9Kernel.linear;
  double _penalty = 2;
  double _gamma = 0.7;
  int? _draggedId;

  late List<Ml9Point> _points;
  late Ml9Split _split;
  late Ml9Model _model;
  late Ml9DecisionSurface _surface;
  late Set<int> _supportIds;
  late double _trainingAccuracy;
  late double _testAccuracy;

  @override
  void initState() {
    super.initState();
    _points = _makeDataset(_dataset);
    _recompute();
  }

  List<Ml9Point> _makeDataset(Ml9Dataset dataset) {
    final noise = switch (dataset) {
      Ml9Dataset.separable => 0.3,
      Ml9Dataset.overlap => 0.75,
      Ml9Dataset.circles => 0.1,
    };
    return makeMl9Dataset(kind: dataset, noise: noise);
  }

  void _recompute() {
    _split = splitMl9Data(_points);
    _model = trainMl9Svm(
      training: _split.train,
      kernel: _kernel,
      penalty: _penalty,
      gamma: _gamma,
    );
    _supportIds = supportMl9Ids(_model);
    _trainingAccuracy = accuracyMl9(_model, _split.train, _kernel, _gamma);
    _testAccuracy = accuracyMl9(_model, _split.test, _kernel, _gamma);
    _surface = calculateMl9DecisionSurface(
      model: _model,
      kernel: _kernel,
      gamma: _gamma,
    );
  }

  void _setDataset(Ml9Dataset value) {
    setState(() {
      _dataset = value;
      _points = _makeDataset(value);
      _recompute();
    });
  }

  void _setKernel(Ml9Kernel value) {
    setState(() {
      _kernel = value;
      _recompute();
    });
  }

  void _setPenalty(double value) {
    setState(() {
      _penalty = value;
      _recompute();
    });
  }

  void _setGamma(double value) {
    setState(() {
      _gamma = value;
      _recompute();
    });
  }

  Offset _pointToCanvas(Ml9Point point, Size size) {
    final viewX = 30 + ((point.x + 2.3) / 4.6) * 520;
    final viewY = 12 + ((2.1 - point.y) / 4.2) * 350;
    return Offset(viewX / 560 * size.width, viewY / 390 * size.height);
  }

  void _startDrag(DragStartDetails details, Size size) {
    Ml9Point? nearest;
    var closestDistance = double.infinity;
    for (final point in _split.train) {
      final canvasPoint = _pointToCanvas(point, size);
      final dx = canvasPoint.dx - details.localPosition.dx;
      final dy = canvasPoint.dy - details.localPosition.dy;
      final distance = dx * dx + dy * dy;
      if (distance < closestDistance) {
        closestDistance = distance;
        nearest = point;
      }
    }
    final radius = math.max(12, size.width * 8 / 560);
    if (nearest != null && closestDistance <= radius * radius) {
      setState(() => _draggedId = nearest!.id);
    }
  }

  void _dragPoint(DragUpdateDetails details, Size size) {
    final id = _draggedId;
    if (id == null) return;
    final point = mapMl9PlotPosition(
      dx: details.localPosition.dx,
      dy: details.localPosition.dy,
      width: size.width,
      height: size.height,
      id: id,
      label: _points.firstWhere((sample) => sample.id == id).label,
    );
    setState(() {
      _points = moveMl9Point(_points, id, point.x, point.y);
      _recompute();
    });
  }

  void _endDrag(DragEndDetails details) {
    if (_draggedId == null) return;
    setState(() => _draggedId = null);
  }

  @override
  Widget build(BuildContext context) {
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
                  'MACHINE LEARNING · ML-9',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Support Vector Machine',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Find a maximum-margin separator. Compare kernel functions and move a sample to see how support vectors influence the learned boundary.',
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
                  'SVM controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Dataset',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml9Dataset>(
                  value: _dataset,
                  items: const [
                    (
                      Ml9Dataset.separable,
                      'Separable classes',
                      Color(0xFF3D7191),
                    ),
                    (
                      Ml9Dataset.overlap,
                      'Overlapping classes',
                      Color(0xFFA24D64),
                    ),
                    (
                      Ml9Dataset.circles,
                      'Concentric circles',
                      Color(0xFFD18B42),
                    ),
                  ],
                  onChanged: _setDataset,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Kernel',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml9Kernel>(
                  value: _kernel,
                  items: const [
                    (Ml9Kernel.linear, 'Linear', Color(0xFF3D7191)),
                    (
                      Ml9Kernel.polynomial,
                      'Polynomial (degree 2)',
                      Color(0xFF74243A),
                    ),
                    (Ml9Kernel.rbf, 'RBF', Color(0xFFD18B42)),
                  ],
                  onChanged: _setKernel,
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Regularization C',
                  value: _penalty,
                  min: 0.2,
                  max: 8,
                  divisions: 39,
                  format: (value) => value.toStringAsFixed(1),
                  onChanged: _setPenalty,
                ),
                SimSlider(
                  label: 'Gamma',
                  value: _gamma,
                  min: 0.1,
                  max: 2.5,
                  divisions: 24,
                  format: (value) => value.toStringAsFixed(1),
                  onChanged: _setGamma,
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
                      label: 'Support vectors',
                      value: '${_supportIds.length}',
                      caption: 'Training points with nonzero α',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Training accuracy',
                      value: formatMl9Percent(_trainingAccuracy),
                      caption: 'Current fitted model',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Test accuracy',
                      value: formatMl9Percent(_testAccuracy),
                      caption: 'Held-out generated examples',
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
                  'Decision boundary and margin',
                  'Drag a training sample; the SVM is retrained from the updated dataset.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 560 / 390,
                  caption:
                      '${labelMl9Kernel(_kernel)} kernel · ${_supportIds.length} support vectors',
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (details) => _startDrag(details, size),
                        onPanUpdate: (details) => _dragPoint(details, size),
                        onPanEnd: _endDrag,
                        onPanCancel: () => setState(() => _draggedId = null),
                        child: CustomPaint(
                          size: size,
                          painter: _SvmPlotPainter(
                            surface: _surface,
                            test: _split.test,
                            training: _split.train,
                            supportIds: _supportIds,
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
                    _LegendItem(color: Color(0xFF3D7191), label: 'Class 0'),
                    _LegendItem(color: Color(0xFFA24D64), label: 'Class 1'),
                    _LegendItem(
                      color: Color(0xFF262027),
                      label: 'Dark ring: support vector',
                      outlined: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Thick line: decision boundary · dashed: ±1 margin · dark ring: support vector. White-filled points are held out.',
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
                  'How the controls affect the margin',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'C controls the penalty for classification errors: a large C favors fitting training points, while a smaller C permits a wider margin. Gamma changes the reach of RBF and polynomial kernel responses. Nonlinear kernels can fit curved groups that a linear separator cannot.',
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

class _SvmPlotPainter extends CustomPainter {
  final Ml9DecisionSurface surface;
  final List<Ml9Point> test;
  final List<Ml9Point> training;
  final Set<int> supportIds;

  const _SvmPlotPainter({
    required this.surface,
    required this.test,
    required this.training,
    required this.supportIds,
  });

  Offset _map(Ml9Point point, Size size) {
    final viewX = 30 + ((point.x + 2.3) / 4.6) * 520;
    final viewY = 12 + ((2.1 - point.y) / 4.2) * 350;
    return Offset(viewX / 560 * size.width, viewY / 390 * size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final cell in surface.cells) {
      final color = cell.decision >= 0 ? _regionColors[1] : _regionColors[0];
      canvas.drawRect(
        Rect.fromLTWH(
          cell.x / 560 * size.width,
          cell.y / 390 * size.height,
          cell.width / 560 * size.width,
          cell.height / 390 * size.height,
        ),
        Paint()..color = color,
      );
    }

    for (final segment in surface.contours) {
      final isBoundary = segment.levelIndex == 1;
      final paint = Paint()
        ..color = isBoundary ? const Color(0xFF291B27) : _marginColor
        ..strokeWidth = isBoundary ? 2.5 : 1.2;
      if (!isBoundary) paint.strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(segment.x1 / 560 * size.width, segment.y1 / 390 * size.height),
        Offset(segment.x2 / 560 * size.width, segment.y2 / 390 * size.height),
        paint,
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
      final center = _map(point, size);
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
      final center = _map(point, size);
      final isSupport = supportIds.contains(point.id);
      final radius = isSupport ? 6.3 : 3.8;
      if (isSupport) {
        canvas.drawCircle(
          center,
          radius + 1,
          Paint()
            ..color = const Color(0xFF262027)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = _classColors[point.label],
      );
      canvas.drawCircle(
        center,
        radius,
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
        style: const TextStyle(color: AppColors.muted, fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _SvmPlotPainter oldDelegate) =>
      oldDelegate.surface != surface ||
      oldDelegate.test != test ||
      oldDelegate.training != training ||
      oldDelegate.supportIds != supportIds;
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
