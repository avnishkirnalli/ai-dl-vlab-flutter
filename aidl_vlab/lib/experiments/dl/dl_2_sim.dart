import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_2_math.dart';

class Dl2Simulation extends StatefulWidget {
  const Dl2Simulation({super.key});

  @override
  State<Dl2Simulation> createState() => _Dl2SimulationState();
}

class _Dl2SimulationState extends State<Dl2Simulation> {
  static const _totalEpochs = 300;
  static const _learningRate = 0.025;
  final Dl2Dataset _dataset = createDl2Dataset();
  int _degree = 3;
  Dl2Regularization _regularization = Dl2Regularization.none;
  double _lambda = 0.01;
  List<Dl2Snapshot> _history = const [];
  int _epochIndex = 0;
  bool _running = false;
  bool _completed = false;
  Timer? _timer;

  Dl2Snapshot? get _current => _history.isEmpty ? null : _history[_epochIndex];

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _running = false;
  }

  void _reset() {
    setState(() {
      _stopTimer();
      _completed = false;
      _epochIndex = 0;
      _history = const [];
    });
  }

  void _restartWithSettings({
    int? degree,
    Dl2Regularization? regularization,
    double? lambda,
  }) {
    setState(() {
      _stopTimer();
      if (degree != null) _degree = degree;
      if (regularization != null) _regularization = regularization;
      if (lambda != null) _lambda = lambda;
      _completed = false;
      _epochIndex = 0;
      _history = const [];
    });
  }

  void _runOrPause() {
    if (_running) {
      setState(_stopTimer);
      return;
    }

    setState(() {
      if (_history.isEmpty) {
        _history = trainDl2Model(
          degree: _degree,
          regularization: _regularization,
          lambda: _lambda,
          dataset: _dataset,
          learningRate: _learningRate,
        );
        _epochIndex = 0;
      } else if (_completed) {
        _epochIndex = 0;
      }
      _completed = false;
      _running = true;
      _timer = Timer.periodic(const Duration(milliseconds: 35), (_) {
        if (!mounted) return;
        setState(() {
          if (_epochIndex >= _history.length - 1) {
            _stopTimer();
            _completed = true;
          } else {
            _epochIndex++;
            if (_epochIndex == _history.length - 1) {
              _stopTimer();
              _completed = true;
            }
          }
        });
      });
    });
  }

  void _nextStep() {
    if (_history.isEmpty || _running || _epochIndex >= _history.length - 1) {
      return;
    }
    setState(() {
      _epochIndex++;
      _completed = _epochIndex == _history.length - 1;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final currentEpoch = current?.epoch ?? 0;
    final fitStatus = current == null
        ? 'Not trained yet'
        : current.trainLoss > 0.12
        ? 'Possible underfitting'
        : current.validationLoss > current.trainLoss * 1.8
        ? 'Possible overfitting'
        : 'Reasonable fit';

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'DEEP LEARNING · DL-4',
                      style: TextStyle(
                        color: AppColors.maroon,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    _statusPill(
                      _running
                          ? 'Training'
                          : _completed
                          ? 'Completed'
                          : 'Ready',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Overfitting and Regularization',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Explore how model complexity and regularization affect training and validation performance.',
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
                  'Model controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SimSlider(
                  label: 'Model complexity',
                  value: _degree.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  format: (value) => 'Degree ${value.round()}',
                  onChanged: (value) =>
                      _restartWithSettings(degree: value.round()),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Regularization',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Dl2Regularization>(
                  value: _regularization,
                  items: const [
                    (Dl2Regularization.none, 'None', null),
                    (Dl2Regularization.l1, 'L1', null),
                    (Dl2Regularization.l2, 'L2', null),
                  ],
                  onChanged: (value) =>
                      _restartWithSettings(regularization: value),
                ),
                const SizedBox(height: 10),
                Opacity(
                  opacity: _regularization == Dl2Regularization.none ? 0.55 : 1,
                  child: IgnorePointer(
                    ignoring: _regularization == Dl2Regularization.none,
                    child: SimSlider(
                      label: 'Regularization strength',
                      value: _lambda,
                      min: 0,
                      max: 0.2,
                      divisions: 40,
                      format: (value) => value.toStringAsFixed(3),
                      onChanged: (value) => _restartWithSettings(lambda: value),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  '70 reproducible sine samples · 50 training / 20 validation',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _runOrPause,
                      icon: Icon(
                        _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        _running
                            ? 'Pause'
                            : _completed
                            ? 'Run Again'
                            : _history.isNotEmpty
                            ? 'Resume'
                            : 'Run Training',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Reset'),
                    ),
                    OutlinedButton.icon(
                      onPressed:
                          _history.isEmpty ||
                              _running ||
                              _epochIndex >= _history.length - 1
                          ? null
                          : _nextStep,
                      icon: const Icon(Icons.skip_next_rounded),
                      label: const Text('Next Step'),
                    ),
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
                      'Epoch $currentEpoch / $_totalEpochs',
                      style: const TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: currentEpoch / _totalEpochs,
                    minHeight: 7,
                    color: AppColors.maroon,
                    backgroundColor: AppColors.line,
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
                _panelHeading(
                  'Model Fit',
                  'How closely does the model follow the data?',
                  fitStatus,
                ),
                SimPanel(
                  aspectRatio: 600 / 260,
                  caption: 'Data and fitted polynomial',
                  child: CustomPaint(
                    painter: _Dl2ModelPainter(
                      dataset: _dataset,
                      weights: current?.weights,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _legendDot(AppColors.maroonLight, 'Training data'),
                    _legendDot(AppColors.gold, 'Validation data'),
                    _legendDot(const Color(0xFF2F7770), 'Model prediction'),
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
                _panelHeading(
                  'Training progress',
                  'Training and validation loss over epochs',
                  null,
                ),
                SimPanel(
                  aspectRatio: 600 / 220,
                  caption: 'Loss by epoch',
                  child: CustomPaint(
                    painter: _Dl2LossPainter(
                      history: _history,
                      currentEpoch: currentEpoch,
                    ),
                    child: _history.isEmpty
                        ? const Center(
                            child: Text(
                              'Press Run Training to generate loss curves.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _legendDot(AppColors.maroonLight, 'Training loss'),
                    _legendDot(AppColors.gold, 'Validation loss'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _metrics(current),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'What should you observe?',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _explanation(
                  'Underfitting',
                  'A model that is too simple may fail to capture the underlying pattern. Both training and validation loss can remain high.',
                ),
                const SizedBox(height: 8),
                _explanation(
                  'Overfitting',
                  'A highly complex model can fit training noise. Training loss may fall while validation loss remains high or rises.',
                ),
                const SizedBox(height: 8),
                _explanation(
                  'Regularization',
                  'L1 and L2 add a penalty to model weights. This can discourage overly complex fits and improve generalization.',
                ),
                const SizedBox(height: 10),
                const Text(
                  'Educational simulation using a polynomial model and synthetic data. Results depend on the selected model settings.',
                  style: TextStyle(
                    color: AppColors.muted,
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

  Widget _metrics(Dl2Snapshot? current) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _metric(
              'Training loss',
              current?.trainLoss.toStringAsFixed(4) ?? '—',
              width,
            ),
            _metric(
              'Validation loss',
              current?.validationLoss.toStringAsFixed(4) ?? '—',
              width,
            ),
            _metric('Model degree', '$_degree', width),
            _metric('Regularization', _regularization.shortLabel, width),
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
            color: AppColors.muted,
            fontSize: 11.5,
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
                color: AppColors.maroon,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _panelHeading(String title, String subtitle, String? status) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.maroonDark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            if (status != null) _statusPill(status),
          ],
        ),
      );

  Widget _statusPill(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      value,
      style: const TextStyle(
        color: AppColors.maroonDark,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircleAvatar(radius: 4, backgroundColor: color),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
    ],
  );

  Widget _explanation(String title, String body) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.maroon,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          body,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            height: 1.45,
          ),
        ),
      ],
    ),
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

class _Dl2ModelPainter extends CustomPainter {
  final Dl2Dataset dataset;
  final List<double>? weights;

  const _Dl2ModelPainter({required this.dataset, required this.weights});

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = size.height / 2;
    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1,
    );
    for (final point in dataset.train) {
      _drawPoint(canvas, size, point, AppColors.maroonLight);
    }
    for (final point in dataset.validation) {
      _drawPoint(canvas, size, point, AppColors.gold);
    }
    if (weights == null) return;

    final path = Path();
    for (var index = 0; index < 100; index++) {
      final x = -1 + (2 * index) / 99;
      final y = dl2Predict(weights!, x);
      final offset = Offset(
        ((x + 1) / 2) * size.width,
        baseline - y * (size.height * 0.38),
      );
      if (index == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF4BB3A4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  void _drawPoint(Canvas canvas, Size size, Dl2Point point, Color color) {
    final position = Offset(
      ((point.x + 1) / 2) * size.width,
      size.height / 2 - point.y * (size.height * 0.38),
    );
    canvas.drawCircle(
      position,
      3.2,
      Paint()..color = color.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_Dl2ModelPainter oldDelegate) =>
      oldDelegate.dataset != dataset || oldDelegate.weights != weights;
}

class _Dl2LossPainter extends CustomPainter {
  final List<Dl2Snapshot> history;
  final int currentEpoch;

  const _Dl2LossPainter({required this.history, required this.currentEpoch});

  @override
  void paint(Canvas canvas, Size size) {
    final visible = history
        .where((item) => item.epoch <= currentEpoch)
        .toList();
    final gridPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (final fraction in const [0.25, 0.5, 0.75]) {
      final y = size.height * fraction;
      canvas.drawLine(
        Offset.zero.translate(0, y),
        Offset(size.width, y),
        gridPaint,
      );
    }
    if (visible.length < 2) return;

    final maxLoss = math.max(
      0.1,
      visible.fold<double>(
        0,
        (maximum, item) =>
            math.max(maximum, math.max(item.trainLoss, item.validationLoss)),
      ),
    );
    Path makePath(double Function(Dl2Snapshot) select) {
      final path = Path();
      for (var index = 0; index < visible.length; index++) {
        final x = index / (visible.length - 1) * size.width;
        final y =
            size.height -
            (select(visible[index]) / maxLoss) * (size.height - 15);
        if (index == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      return path;
    }

    for (final entry in [
      (
        select: (Dl2Snapshot item) => item.trainLoss,
        color: AppColors.maroonLight,
      ),
      (
        select: (Dl2Snapshot item) => item.validationLoss,
        color: AppColors.gold,
      ),
    ]) {
      canvas.drawPath(
        makePath(entry.select),
        Paint()
          ..color = entry.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Dl2LossPainter oldDelegate) =>
      oldDelegate.history != history ||
      oldDelegate.currentEpoch != currentEpoch;
}
