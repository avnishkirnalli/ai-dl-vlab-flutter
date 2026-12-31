import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_1_math.dart';

const _optimizers = Dl1Optimizer.values;
const _optimizerColors = <Dl1Optimizer, Color>{
  Dl1Optimizer.sgd: Color(0xFFA34D62),
  Dl1Optimizer.momentum: Color(0xFFD18A45),
  Dl1Optimizer.rmsProp: Color(0xFF528B82),
  Dl1Optimizer.adam: Color(0xFF6979B8),
};

class Dl1Simulation extends StatefulWidget {
  const Dl1Simulation({super.key});

  @override
  State<Dl1Simulation> createState() => _Dl1SimulationState();
}

class _Dl1SimulationState extends State<Dl1Simulation> {
  Dl1Optimizer _optimizer = Dl1Optimizer.adam;
  double _learningRate = 0.08;
  int _epochs = 100;
  int _selectedStep = 0;
  bool _showComparison = true;
  bool _running = false;
  late Map<Dl1Optimizer, List<Dl1Point>> _trajectories;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _rebuildTrajectories();
  }

  void _rebuildTrajectories() {
    _trajectories = {
      for (final optimizer in _optimizers)
        optimizer: trainDl1(
          optimizer: optimizer,
          learningRate: _learningRate,
          epochs: _epochs,
        ),
    };
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _running = false;
  }

  void _advance() {
    if (_selectedStep >= _epochs) {
      _stopTimer();
      return;
    }
    setState(() {
      _selectedStep++;
      if (_selectedStep >= _epochs) _stopTimer();
    });
  }

  void _runOrPause() {
    if (_running) {
      setState(_stopTimer);
      return;
    }
    if (_selectedStep >= _epochs) {
      setState(() => _selectedStep = 0);
    }
    setState(() {
      _running = true;
      _timer = Timer.periodic(const Duration(milliseconds: 55), (_) {
        if (!mounted) return;
        _advance();
      });
    });
  }

  void _reset() {
    setState(() {
      _stopTimer();
      _selectedStep = 0;
    });
  }

  void _changeParameters({double? learningRate, int? epochs}) {
    setState(() {
      _stopTimer();
      if (learningRate != null) _learningRate = learningRate;
      if (epochs != null) _epochs = epochs;
      _selectedStep = 0;
      _rebuildTrajectories();
    });
  }

  void _changeOptimizer(Dl1Optimizer optimizer) {
    if (optimizer == _optimizer) return;
    setState(() {
      _stopTimer();
      _optimizer = optimizer;
      _selectedStep = 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activePoints = _trajectories[_optimizer]!;
    final currentPoint = activePoints[_selectedStep];
    final finished = _selectedStep >= _epochs;
    final comparisonRows =
        _optimizers
            .map(
              (optimizer) =>
                  MapEntry(optimizer, _trajectories[optimizer]!.last.loss),
            )
            .toList()
          ..sort((a, b) => a.value.compareTo(b.value));

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DEEP LEARNING · DL-1',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Optimizers and Learning Rate Comparison',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Explore how different optimizers update model parameters to minimize a loss function.',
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
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Optimizer',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentPicker<Dl1Optimizer>(
                  value: _optimizer,
                  items: [
                    for (final optimizer in _optimizers)
                      (optimizer, optimizer.label, _optimizerColors[optimizer]),
                  ],
                  onChanged: _changeOptimizer,
                ),
                const SizedBox(height: 12),
                SimSlider(
                  label: 'Learning rate',
                  value: _learningRate,
                  min: 0.005,
                  max: 0.3,
                  divisions: 59,
                  format: (value) => value.toStringAsFixed(3),
                  onChanged: (value) => _changeParameters(learningRate: value),
                ),
                SimSlider(
                  label: 'Training steps',
                  value: _epochs.toDouble(),
                  min: 20,
                  max: 200,
                  divisions: 18,
                  format: (value) => value.round().toString(),
                  onChanged: (value) =>
                      _changeParameters(epochs: (value / 10).round() * 10),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Checkbox(
                      value: _showComparison,
                      onChanged: (value) => setState(
                        () => _showComparison = value ?? _showComparison,
                      ),
                      activeColor: AppColors.maroon,
                    ),
                    const Expanded(
                      child: Text(
                        'Compare all optimizers after training',
                        style: TextStyle(color: AppColors.ink, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Optimization path',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.maroonDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _running
                      ? 'Training in progress...'
                      : finished
                      ? 'Training completed'
                      : 'Press Run to begin training',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 10),
                SimPanel(
                  aspectRatio: 590 / 350,
                  caption: 'Parameter space · loss minimized',
                  child: CustomPaint(
                    painter: _Dl1PathPainter(
                      active: activePoints,
                      trajectories: _trajectories,
                      optimizer: _optimizer,
                      selectedStep: _selectedStep,
                      showComparison: _showComparison && finished,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _legendDot(const Color(0xFF7C6B61), 'Start'),
                    _legendDot(
                      _optimizerColors[_optimizer]!,
                      'Current position',
                    ),
                    _legendDot(AppColors.right, 'Target minimum'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Training progress',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '$_selectedStep / $_epochs',
                      style: const TextStyle(
                        color: AppColors.maroonDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Slider(
                  key: const ValueKey('dl3-progress-slider'),
                  value: _selectedStep.toDouble(),
                  min: 0,
                  max: _epochs.toDouble(),
                  divisions: _epochs,
                  onChanged: _running
                      ? null
                      : (value) =>
                            setState(() => _selectedStep = value.round()),
                ),
                SimControls(
                  running: _running,
                  playLabel: finished ? 'Run Again' : 'Run',
                  onPlay: _runOrPause,
                  onStep: _running || finished ? null : _advance,
                  onReset: _reset,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _metrics(currentPoint, activePoints.last, finished),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Optimizer idea',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _optimizerDescription(_optimizer),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Optimizer comparison',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  finished
                      ? 'Final loss after $_epochs training steps'
                      : 'Run the selected optimizer to unlock the comparison',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                if (finished) ...[
                  const SizedBox(height: 14),
                  for (final row in comparisonRows)
                    _comparisonRow(row.key, row.value),
                ],
                const SizedBox(height: 10),
                const Text(
                  'Lower loss means the model is closer to a minimum. The best optimizer can change when the learning rate or training steps change.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Experiment and observe',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  '• Run each optimizer with the same learning rate.\n'
                  '• Pause training and inspect the current parameters.\n'
                  '• Change the learning rate and run the experiment again.\n'
                  '• Compare final loss values after training completes.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metrics(Dl1Point current, Dl1Point finalPoint, bool finished) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _metric('Current loss', current.loss.toStringAsFixed(4), itemWidth),
            _metric('Parameter x', current.x.toStringAsFixed(3), itemWidth),
            _metric('Parameter y', current.y.toStringAsFixed(3), itemWidth),
            _metric(
              'Final loss',
              finished ? finalPoint.loss.toStringAsFixed(4) : '—',
              itemWidth,
            ),
          ],
        );
      },
    );
  }

  Widget _metric(String label, String value, double width) => Container(
    width: width,
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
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
            fontSize: 11.5,
            color: AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.maroon,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _comparisonRow(Dl1Optimizer optimizer, double loss) {
    final progress = (1 - loss / 10).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 5,
                  backgroundColor: _optimizerColors[optimizer],
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    optimizer.label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                color: _optimizerColors[optimizer],
                backgroundColor: AppColors.line,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                loss.toStringAsFixed(4),
                style: const TextStyle(
                  color: AppColors.maroonDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircleAvatar(radius: 4, backgroundColor: color),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
    ],
  );

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

String _optimizerDescription(Dl1Optimizer optimizer) => switch (optimizer) {
  Dl1Optimizer.sgd => 'SGD updates parameters using the current gradient. Each step follows the local downhill direction.',
  Dl1Optimizer.momentum => 'Momentum combines the current gradient with a fraction of the previous update, helping movement build speed in consistent directions.',
  Dl1Optimizer.rmsProp => 'RMSProp adapts each parameter’s step size using a moving average of squared gradients.',
  Dl1Optimizer.adam => 'Adam combines momentum with adaptive per-parameter step sizes using moving averages of gradients and squared gradients.',
};

class _Dl1PathPainter extends CustomPainter {
  final List<Dl1Point> active;
  final Map<Dl1Optimizer, List<Dl1Point>> trajectories;
  final Dl1Optimizer optimizer;
  final int selectedStep;
  final bool showComparison;

  const _Dl1PathPainter({
    required this.active,
    required this.trajectories,
    required this.optimizer,
    required this.selectedStep,
    required this.showComparison,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0;
    const top = 16.0;
    const right = 12.0;
    const bottom = 28.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    final gridPaint = Paint()
      ..color = const Color(0xFF2A3044)
      ..strokeWidth = 1;
    for (var i = 0; i <= 10; i++) {
      final x = plot.left + plot.width * i / 10;
      final y = plot.top + plot.height * i / 10;
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), gridPaint);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }

    Offset toCanvas(Dl1Point point) => Offset(
      plot.left + (point.x + 5) / 10 * plot.width,
      plot.top + (5 - point.y) / 10 * plot.height,
    );

    if (showComparison) {
      for (final other in _optimizers.where((item) => item != optimizer)) {
        _drawPath(
          canvas,
          trajectories[other]!,
          _optimizerColors[other]!,
          plot,
          dashed: true,
        );
      }
    }
    _drawPath(
      canvas,
      active.take(selectedStep + 1).toList(),
      _optimizerColors[optimizer]!,
      plot,
    );

    canvas.drawCircle(
      toCanvas(active.first),
      4,
      Paint()..color = const Color(0xFF7C6B61),
    );
    canvas.drawCircle(
      toCanvas(const Dl1Point(x: 2, y: -1, loss: 0)),
      5,
      Paint()..color = AppColors.right,
    );
    final current = toCanvas(active[selectedStep]);
    canvas.drawCircle(
      current,
      7,
      Paint()..color = _optimizerColors[optimizer]!,
    );
    canvas.drawCircle(
      current,
      7,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawLabel(canvas, '5', Offset(4, plot.top - 5));
    _drawLabel(canvas, '0', Offset(4, plot.center.dy - 5));
    _drawLabel(canvas, '−5', Offset(1, plot.bottom - 10));
    _drawLabel(
      canvas,
      'Parameter x',
      Offset(plot.center.dx - 25, size.height - 16),
    );
  }

  void _drawPath(
    Canvas canvas,
    List<Dl1Point> points,
    Color color,
    Rect plot, {
    bool dashed = false,
  }) {
    if (points.length < 2) return;
    Offset toCanvas(Dl1Point point) => Offset(
      plot.left + (point.x + 5) / 10 * plot.width,
      plot.top + (5 - point.y) / 10 * plot.height,
    );

    final paint = Paint()
      ..color = color.withValues(alpha: dashed ? 0.65 : 1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = dashed ? 1.7 : 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (!dashed) {
      final path = Path()
        ..moveTo(toCanvas(points.first).dx, toCanvas(points.first).dy);
      for (final point in points.skip(1)) {
        final offset = toCanvas(point);
        path.lineTo(offset.dx, offset.dy);
      }
      canvas.drawPath(path, paint);
      return;
    }

    for (var index = 1; index < points.length; index++) {
      final start = toCanvas(points[index - 1]);
      final end = toCanvas(points[index]);
      final delta = end - start;
      final length = delta.distance;
      if (length == 0) continue;
      final direction = delta / length;
      var position = 0.0;
      while (position < length) {
        final segmentEnd = math.min(position + 5, length);
        canvas.drawLine(
          start + direction * position,
          start + direction * segmentEnd,
          paint,
        );
        position += 10;
      }
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white70, fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_Dl1PathPainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.trajectories != trajectories ||
      oldDelegate.optimizer != optimizer ||
      oldDelegate.selectedStep != selectedStep ||
      oldDelegate.showComparison != showComparison;
}
