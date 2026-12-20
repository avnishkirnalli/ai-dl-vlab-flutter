import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'sc_5_math.dart';

const Color _dataColor = Color(0xFFFF6B6B);
const Color _bmuColor = Color(0xFFE8A317);
const Color _neighborColor = Color(0xFFCC6600);

/// Interactive Kohonen Self-Organizing Map (SOM) simulation for SC-5.
class Sc5Simulation extends StatefulWidget {
  const Sc5Simulation({super.key});

  @override
  State<Sc5Simulation> createState() => _Sc5SimulationState();
}

class _Sc5SimulationState extends State<Sc5Simulation> {
  int _gridSize = 5;
  double _learningRate = 0.5;
  double _radius = 2.0;
  int _maxIterations = 100;
  int _iteration = 0;
  int _seed = 42;
  bool _autoTrain = false;
  late List<List<Sc5SomNode>> _grid;
  Sc5StepResult? _lastStep;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _grid = sc5InitGrid(_gridSize, seed: _seed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _reset({bool newSeed = false}) {
    _stopAuto();
    setState(() {
      if (newSeed) _seed++;
      _grid = sc5InitGrid(_gridSize, seed: _seed);
      _iteration = 0;
      _lastStep = null;
    });
  }

  void _step([int count = 1]) {
    if (_iteration >= _maxIterations) {
      _stopAuto();
      return;
    }
    var g = _grid;
    var iter = _iteration;
    Sc5StepResult? last;
    for (var i = 0; i < count && iter < _maxIterations; i++) {
      last = sc5TrainStep(
        grid: g,
        iteration: iter,
        maxIterations: _maxIterations,
        initialLr: _learningRate,
        initialRadius: _radius,
      );
      g = last.grid;
      iter = last.iteration;
    }
    setState(() {
      _grid = g;
      _iteration = iter;
      _lastStep = last;
    });
    if (_iteration >= _maxIterations) _stopAuto();
  }

  void _toggleAuto() {
    if (_autoTrain) {
      _stopAuto();
      return;
    }
    setState(() => _autoTrain = true);
    _timer = Timer.periodic(const Duration(milliseconds: 220), (t) {
      if (!mounted || _iteration >= _maxIterations) {
        _stopAuto();
        return;
      }
      _step(1);
    });
  }

  void _stopAuto() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() => _autoTrain = false);
  }

  @override
  Widget build(BuildContext context) {
    final decay = (1.0 - _iteration / _maxIterations).clamp(0.0, 1.0);
    final curLr = _learningRate * decay;
    final curRadius = _radius * decay;
    final qErr = sc5QuantizationError(_grid);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildControlsCard(),
        const SizedBox(height: 12),
        _buildKpiRow(curLr, curRadius, qErr),
        const SizedBox(height: 12),
        _buildMapCard(curRadius),
        if (_lastStep != null) ...[
          const SizedBox(height: 12),
          _buildStepDetailsCard(_lastStep!),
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
            'SOM PARAMETERS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          SimSlider(
            label: 'Grid Size (N×N)',
            value: _gridSize.toDouble(),
            min: 3,
            max: 8,
            divisions: 5,
            format: (v) => '${v.round()}×${v.round()}',
            onChanged: (v) {
              _stopAuto();
              setState(() {
                _gridSize = v.round();
                _grid = sc5InitGrid(_gridSize, seed: _seed);
                _iteration = 0;
                _lastStep = null;
              });
            },
          ),
          SimSlider(
            label: 'Initial Learning Rate (η₀)',
            value: _learningRate,
            min: 0.1,
            max: 1.0,
            divisions: 9,
            format: (v) => v.toStringAsFixed(1),
            onChanged: (v) => setState(
              () => _learningRate = double.parse(v.toStringAsFixed(1)),
            ),
          ),
          SimSlider(
            label: 'Initial Neighborhood (σ₀)',
            value: _radius,
            min: 1.0,
            max: 4.0,
            divisions: 6,
            format: (v) => v.toStringAsFixed(1),
            onChanged: (v) =>
                setState(() => _radius = double.parse(v.toStringAsFixed(1))),
          ),
          SimSlider(
            label: 'Max Iterations',
            value: _maxIterations.toDouble(),
            min: 50,
            max: 300,
            divisions: 5,
            format: (v) => '${v.round()}',
            onChanged: (v) => setState(() => _maxIterations = v.round()),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _toggleAuto,
                icon: Icon(
                  _autoTrain ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 18,
                ),
                label: Text(_autoTrain ? 'Pause' : 'Auto-Train'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _iteration >= _maxIterations ? null : () => _step(1),
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Step'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed:
                    _iteration >= _maxIterations ? null : () => _step(10),
                icon: const Icon(Icons.fast_forward_rounded, size: 18),
                label: const Text('Train 10'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              ),
              OutlinedButton.icon(
                onPressed: () => _reset(newSeed: true),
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

  Widget _buildKpiRow(double curLr, double curRadius, double qErr) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _KpiTile(label: 'Iteration', value: '$_iteration / $_maxIterations'),
        _KpiTile(label: 'Learning Rate', value: curLr.toStringAsFixed(3)),
        _KpiTile(label: 'Radius σ', value: curRadius.toStringAsFixed(2)),
        _KpiTile(label: 'Quant. Error', value: qErr.toStringAsFixed(4)),
      ],
    );
  }

  Widget _buildMapCard(double curRadius) {
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'SOM Grid & Data Space',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: const [
              _LegendDot(color: _dataColor, label: 'Data points'),
              _LegendDot(color: _bmuColor, label: 'BMU'),
              _LegendDot(color: _neighborColor, label: 'Neighbors'),
              _LegendDot(color: AppColors.maroon, label: 'SOM nodes'),
            ],
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 1.0,
            child: CustomPaint(
              painter: _SomPainter(
                grid: _grid,
                currentInput: _lastStep?.input,
                bmuI: _lastStep?.bmuI,
                bmuJ: _lastStep?.bmuJ,
                currentRadius: curRadius,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepDetailsCard(Sc5StepResult s) {
    final bmuNode = _grid[s.bmuI][s.bmuJ];
    return _CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Current Step Details',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Input x = [${s.input[0].toStringAsFixed(2)}, ${s.input[1].toStringAsFixed(2)}]\n'
            'BMU grid position: (${s.bmuI}, ${s.bmuJ})\n'
            'BMU updated weights: [${bmuNode.w0.toStringAsFixed(3)}, ${bmuNode.w1.toStringAsFixed(3)}]\n'
            'Distance before update: ${s.bmuDistance.toStringAsFixed(4)}',
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.muted,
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
  const _KpiTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 120, maxWidth: 220),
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
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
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
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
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

class _SomPainter extends CustomPainter {
  final List<List<Sc5SomNode>> grid;
  final List<double>? currentInput;
  final int? bmuI;
  final int? bmuJ;
  final double currentRadius;

  _SomPainter({
    required this.grid,
    required this.currentInput,
    required this.bmuI,
    required this.bmuJ,
    required this.currentRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 22.0;
    final w = math.max(10.0, size.width - pad * 2);
    final h = math.max(10.0, size.height - pad * 2);
    double sx(double x) => pad + x * w;
    double sy(double y) => pad + (1.0 - y) * h;

    // Frame & subtle grid
    canvas.drawRect(
      Rect.fromLTWH(pad, pad, w, h),
      Paint()..color = AppColors.cream,
    );
    final gPaint = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final t = i / 4.0;
      canvas.drawLine(Offset(sx(t), pad), Offset(sx(t), pad + h), gPaint);
      canvas.drawLine(Offset(pad, sy(t)), Offset(pad + w, sy(t)), gPaint);
    }

    // SOM lattice edges
    final edgePaint = Paint()
      ..color = AppColors.maroon.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    final n = grid.length;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final node = grid[i][j];
        final pt = Offset(sx(node.w0), sy(node.w1));
        if (j < n - 1) {
          final right = grid[i][j + 1];
          canvas.drawLine(pt, Offset(sx(right.w0), sy(right.w1)), edgePaint);
        }
        if (i < n - 1) {
          final down = grid[i + 1][j];
          canvas.drawLine(pt, Offset(sx(down.w0), sy(down.w1)), edgePaint);
        }
      }
    }

    // Data points
    for (final p in sc5DataPoints) {
      final isCur = currentInput != null &&
          currentInput![0] == p[0] &&
          currentInput![1] == p[1];
      final pt = Offset(sx(p[0]), sy(p[1]));
      if (isCur) {
        canvas.drawCircle(
          pt,
          10,
          Paint()..color = _bmuColor.withValues(alpha: 0.3),
        );
      }
      canvas.drawCircle(pt, isCur ? 6.5 : 5, Paint()..color = _dataColor);
      canvas.drawCircle(
        pt,
        isCur ? 6.5 : 5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }

    // SOM nodes
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final node = grid[i][j];
        final isBmu = bmuI == i && bmuJ == j;
        final dist = (bmuI != null && bmuJ != null)
            ? math.sqrt(
                math.pow(bmuI! - i, 2) + math.pow(bmuJ! - j, 2),
              )
            : double.infinity;
        final inNb = !isBmu && dist <= currentRadius;
        final pt = Offset(sx(node.w0), sy(node.w1));
        canvas.drawCircle(
          pt,
          isBmu ? 7.5 : (inNb ? 5.2 : 4.0),
          Paint()
            ..color = isBmu
                ? _bmuColor
                : (inNb ? _neighborColor : AppColors.maroon),
        );
        if (isBmu) {
          canvas.drawCircle(
            pt,
            7.5,
            Paint()
              ..color = AppColors.wrong
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      }
    }

    canvas.drawRect(
      Rect.fromLTWH(pad, pad, w, h),
      Paint()
        ..color = AppColors.muted.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _SomPainter old) =>
      old.grid != grid ||
      old.bmuI != bmuI ||
      old.bmuJ != bmuJ ||
      old.currentRadius != currentRadius;
}
