import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'sc_3_math.dart';

const Color _posColor = Color(0xFF1E9E5A);
const Color _negColor = Color(0xFFD93025);

/// Interactive Perceptron & ADALINE Delta-Rule simulation for SC-3.
class Sc3Simulation extends StatefulWidget {
  const Sc3Simulation({super.key});

  @override
  State<Sc3Simulation> createState() => _Sc3SimulationState();
}

class _Sc3SimulationState extends State<Sc3Simulation> {
  Sc3Algorithm _algorithm = Sc3Algorithm.perceptron;
  double _learningRate = 0.1;
  int _maxEpochs = 50;
  List<double> _weights = List<double>.from(sc3InitialWeights);
  int _epoch = 0;
  bool _isTraining = false;
  final List<Sc3EpochRecord> _history = [];
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _stepEpoch() {
    final res = sc3TrainEpoch(
      algorithm: _algorithm,
      data: sc3Dataset,
      weights: _weights,
      learningRate: _learningRate,
    );
    setState(() {
      _weights = res.weights;
      _epoch++;
      _history.add(
        Sc3EpochRecord(
          epoch: _epoch,
          weights: List<double>.from(res.weights),
          totalError: res.totalError,
          misclassified: res.misclassified,
        ),
      );
    });
    if (_algorithm == Sc3Algorithm.perceptron && res.totalError == 0) {
      _stopTraining();
    }
  }

  void _toggleTrain() {
    if (_isTraining) {
      _stopTraining();
      return;
    }
    setState(() => _isTraining = true);
    _timer = Timer.periodic(const Duration(milliseconds: 110), (t) {
      if (!mounted || _epoch >= _maxEpochs) {
        _stopTraining();
        return;
      }
      _stepEpoch();
    });
  }

  void _stopTraining() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() => _isTraining = false);
  }

  void _reset({Sc3Algorithm? algo}) {
    _stopTraining();
    setState(() {
      if (algo != null) _algorithm = algo;
      _weights = List<double>.from(sc3InitialWeights);
      _epoch = 0;
      _history.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final misclassified = sc3CountMisclassified(sc3Dataset, _weights);
    final lastError = _history.isEmpty ? null : _history.last.totalError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildControlsCard(),
        const SizedBox(height: 12),
        _buildKpiRow(misclassified, lastError),
        const SizedBox(height: 12),
        _buildBoundaryCard(),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildErrorHistoryCard(),
        ],
      ],
    );
  }

  Widget _buildControlsCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ALGORITHM & PARAMETERS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Perceptron'),
                selected: _algorithm == Sc3Algorithm.perceptron,
                onSelected: (_) => _reset(algo: Sc3Algorithm.perceptron),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _algorithm == Sc3Algorithm.perceptron
                      ? AppColors.maroon
                      : AppColors.ink,
                ),
              ),
              ChoiceChip(
                label: const Text('ADALINE (Delta Rule)'),
                selected: _algorithm == Sc3Algorithm.adaline,
                onSelected: (_) => _reset(algo: Sc3Algorithm.adaline),
                selectedColor: AppColors.maroon.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _algorithm == Sc3Algorithm.adaline
                      ? AppColors.maroon
                      : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SimSlider(
            label: 'Learning Rate (η)',
            value: _learningRate,
            min: 0.01,
            max: 0.50,
            divisions: 49,
            format: (v) => v.toStringAsFixed(2),
            onChanged: (v) => setState(
              () => _learningRate = double.parse(v.toStringAsFixed(2)),
            ),
          ),
          SimSlider(
            label: 'Max Epochs',
            value: _maxEpochs.toDouble(),
            min: 10,
            max: 100,
            divisions: 9,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _maxEpochs = v.round()),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _toggleTrain,
                icon: Icon(
                  _isTraining ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 18,
                ),
                label: Text(_isTraining ? 'Pause' : 'Train'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _isTraining ? null : _stepEpoch,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Step Epoch'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(int misclassified, double? lastError) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _KpiTile(label: 'Epoch', value: '$_epoch / $_maxEpochs'),
        _KpiTile(
          label: 'Misclassified',
          value: '$misclassified / ${sc3Dataset.length}',
          valueColor: misclassified == 0 ? AppColors.right : AppColors.wrong,
        ),
        _KpiTile(
          label: 'Total Error',
          value: lastError == null ? '—' : lastError.toStringAsFixed(2),
        ),
        _KpiTile(
          label: 'Weights (w₁, w₂, b)',
          value:
              '${_weights[0].toStringAsFixed(2)}, ${_weights[1].toStringAsFixed(2)}, ${_weights[2].toStringAsFixed(2)}',
        ),
      ],
    );
  }

  Widget _buildBoundaryCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                '2D Decision Boundary',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                _algorithm == Sc3Algorithm.perceptron
                    ? 'Hard Threshold (±1)'
                    : 'Linear Output (LMS)',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.maroon,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: const [
              _LegendDot(color: _posColor, label: 'Class +1'),
              _LegendDot(color: _negColor, label: 'Class −1'),
              _LegendDot(color: AppColors.maroon, label: 'w₁x₁ + w₂x₂ + b = 0', isLine: true),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 240,
            child: CustomPaint(
              painter: _BoundaryPainter(weights: _weights),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorHistoryCard() {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Epoch Total Error',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: CustomPaint(
              painter: _ErrorChartPainter(history: _history),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  final Widget child;
  const _CardBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _KpiTile({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 126, maxWidth: 260),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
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
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool isLine;
  const _LegendDot({
    required this.color,
    required this.label,
    this.isLine = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        isLine
            ? Container(width: 12, height: 3, color: color)
            : Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

class _BoundaryPainter extends CustomPainter {
  final List<double> weights;
  _BoundaryPainter({required this.weights});

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 32.0;
    const padR = 12.0;
    const padT = 12.0;
    const padB = 24.0;
    const xMin = 0.0;
    const xMax = 2.6;
    const yMin = 0.0;
    const yMax = 2.8;

    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);
    double sx(double x) => padL + ((x - xMin) / (xMax - xMin)) * w;
    double sy(double y) => padT + h - ((y - yMin) / (yMax - yMin)) * h;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(padL, padT, w, h));

    // Light region shading using coarse cells
    const gridN = 26;
    final cw = w / gridN;
    final ch = h / gridN;
    for (var gx = 0; gx < gridN; gx++) {
      for (var gy = 0; gy < gridN; gy++) {
        final x = xMin + (gx + 0.5) / gridN * (xMax - xMin);
        final y = yMax - (gy + 0.5) / gridN * (yMax - yMin);
        final net = sc3NetInput(x, y, weights);
        canvas.drawRect(
          Rect.fromLTWH(padL + gx * cw, padT + gy * ch, cw + 0.5, ch + 0.5),
          Paint()
            ..color = (net >= 0 ? _posColor : _negColor).withValues(alpha: 0.08),
        );
      }
    }

    // Grid lines
    final gridPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      final gx = xMin + (xMax - xMin) * i / 5;
      final gy = yMin + (yMax - yMin) * i / 5;
      canvas.drawLine(Offset(sx(gx), padT), Offset(sx(gx), padT + h), gridPaint);
      canvas.drawLine(Offset(padL, sy(gy)), Offset(padL + w, sy(gy)), gridPaint);
    }

    // Decision boundary line
    final b = sc3DecisionBoundary(weights);
    if (b != null) {
      canvas.drawLine(
        Offset(sx(b.x1Start), sy(b.x2Start)),
        Offset(sx(b.x1End), sy(b.x2End)),
        Paint()
          ..color = AppColors.maroon
          ..strokeWidth = 2.4,
      );
    }
    canvas.restore();

    // Axes frame
    final axisPaint = Paint()
      ..color = AppColors.muted.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    canvas.drawRect(Rect.fromLTWH(padL, padT, w, h), axisPaint..style = PaintingStyle.stroke);

    // Data points
    for (final p in sc3Dataset) {
      final pt = Offset(sx(p.x1), sy(p.x2));
      final color = p.label == 1 ? _posColor : _negColor;
      final wrong = sc3Classify(p.x1, p.x2, weights) != p.label;
      if (wrong) {
        canvas.drawCircle(
          pt,
          9,
          Paint()
            ..color = AppColors.wrong.withValues(alpha: 0.22),
        );
      }
      canvas.drawCircle(pt, 5.5, Paint()..color = color);
      canvas.drawCircle(
        pt,
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BoundaryPainter old) => old.weights != weights;
}

class _ErrorChartPainter extends CustomPainter {
  final List<Sc3EpochRecord> history;
  _ErrorChartPainter({required this.history});

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;
    const padL = 32.0;
    const padR = 10.0;
    const padT = 8.0;
    const padB = 18.0;
    final w = math.max(10.0, size.width - padL - padR);
    final h = math.max(10.0, size.height - padT - padB);
    final maxErr = math.max(
      1.0,
      history.map((r) => r.totalError).reduce(math.max),
    );
    double sx(int i) =>
        history.length == 1 ? padL + w / 2 : padL + (i / (history.length - 1)) * w;
    double sy(double e) => padT + h - (e / maxErr) * h;

    canvas.drawLine(
      Offset(padL, padT + h),
      Offset(padL + w, padT + h),
      Paint()
        ..color = AppColors.line
        ..strokeWidth = 1,
    );

    final path = Path();
    for (var i = 0; i < history.length; i++) {
      final pt = Offset(sx(i), sy(history[i].totalError));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.maroon
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _ErrorChartPainter old) =>
      old.history.length != history.length;
}
