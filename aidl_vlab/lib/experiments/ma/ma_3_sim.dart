import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ma_3_math.dart';

/// Interactive Calculus & Gradient Descent simulation for MA-3.
class Ma3Simulation extends StatefulWidget {
  const Ma3Simulation({super.key});

  @override
  State<Ma3Simulation> createState() => _Ma3SimulationState();
}

class _Ma3SimulationState extends State<Ma3Simulation> {
  String _presetId = ma3Presets.first.id;
  late final TextEditingController _x0Ctrl;
  late final TextEditingController _lrCtrl;
  late final TextEditingController _momCtrl;

  int _maxIter = ma3Presets.first.maxIter;
  int _cur = 0;
  bool _playing = false;
  double _speed = 1.5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final p = ma3Presets.first;
    _x0Ctrl = TextEditingController(text: '${p.x0}');
    _lrCtrl = TextEditingController(text: '${p.lr}');
    _momCtrl = TextEditingController(text: '${p.momentum}');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _x0Ctrl.dispose();
    _lrCtrl.dispose();
    _momCtrl.dispose();
    super.dispose();
  }

  Ma3Preset get _preset => ma3Presets.firstWhere(
        (p) => p.id == _presetId,
        orElse: () => ma3Presets.first,
      );

  double? _parse(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final v = double.tryParse(t);
    return (v != null && v.isFinite) ? v : null;
  }

  void _stopPlay() {
    _timer?.cancel();
    _timer = null;
    _playing = false;
  }

  void _pickPreset(String id) {
    final p = ma3Presets.firstWhere(
      (q) => q.id == id,
      orElse: () => ma3Presets.first,
    );
    _stopPlay();
    setState(() {
      _presetId = p.id;
      _x0Ctrl.text = '${p.x0}';
      _lrCtrl.text = '${p.lr}';
      _momCtrl.text = '${p.momentum}';
      _maxIter = p.maxIter;
      _cur = 0;
    });
  }

  void _togglePlay(int maxK) {
    if (_playing) {
      setState(() => _stopPlay());
      return;
    }
    if (maxK == 0) return;
    setState(() {
      if (_cur >= maxK) _cur = 0;
      _playing = true;
    });
    _startTimer(maxK);
  }

  void _startTimer(int maxK) {
    _timer?.cancel();
    final intervalMs = math.max(80, (1000 / (_speed * 4)).round());
    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      if (!mounted) {
        _stopPlay();
        return;
      }
      setState(() {
        if (_cur >= maxK) {
          _stopPlay();
        } else {
          _cur++;
          if (_cur >= maxK) _stopPlay();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final x0 = _parse(_x0Ctrl.text);
    final lr = _parse(_lrCtrl.text);
    final momentum = _parse(_momCtrl.text);
    final valid = x0 != null && lr != null && momentum != null;

    final result = valid
        ? runGradientDescent(x0, lr, momentum, maxIter: _maxIter)
        : const GdResult(steps: [], status: GdStatus.maxIter);
    final steps = result.steps;
    final maxK = steps.isNotEmpty ? steps.length - 1 : 0;
    final activeCur = _cur.clamp(0, maxK);
    final currentStep = steps.isNotEmpty ? steps[activeCur] : null;

    final currentCurv =
        currentStep != null ? currentStep.d2fx : (valid ? ma3D2f(x0) : 0.0);
    final localLimit =
        currentCurv > 0 ? 2.0 / currentCurv : double.infinity;
    final isUnstable = valid && lr > localLimit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 01: Landscape & Trajectory Path
        SimPanel(
          aspectRatio: 1.45,
          caption: '01 Function Landscape & Trajectory Path',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  const ml = 42.0, mr = 16.0, x0Min = -2.6, x1Max = 2.4;
                  final pw = size.width - ml - mr;
                  if (pw <= 0) return;
                  final frac = (details.localPosition.dx - ml) / pw;
                  if (frac < 0 || frac > 1) return;
                  final pickedX = ma3Round(x0Min + frac * (x1Max - x0Min), 2);
                  _stopPlay();
                  setState(() {
                    _x0Ctrl.text = '$pickedX';
                    _cur = 0;
                  });
                },
                child: CustomPaint(
                  size: size,
                  painter: _PathPlotPainter(
                    steps: steps,
                    currentStepIndex: activeCur,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Legend
        const Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _Ma3Legend(color: Color(0xFF74243A), label: 'Ball (x_k)'),
            _Ma3Legend(color: Color(0xFFE11D48), label: "Slope f'(x_k)"),
            _Ma3Legend(color: Color(0xFF16A34A), label: 'Global Min (-1.484)'),
            _Ma3Legend(color: Color(0xFFEA580C), label: 'Local Trap (1.332)'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tip: Tap anywhere along the landscape to place the initial guess x0 directly.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: 12),

        // Playback Controls
        _Ma3Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SimControls(
                running: _playing,
                playLabel: activeCur >= maxK && maxK > 0 ? 'Replay' : 'Play',
                onPlay: maxK == 0 ? null : () => _togglePlay(maxK),
                onStep: activeCur >= maxK
                    ? null
                    : () => setState(() {
                          _stopPlay();
                          _cur = math.min(maxK, activeCur + 1);
                        }),
                onReset: () => setState(() {
                  _stopPlay();
                  _cur = 0;
                }),
                extra: [
                  if (activeCur > 0)
                    SimButton(
                      icon: Icons.skip_previous_rounded,
                      label: 'Back',
                      onTap: () => setState(() {
                        _stopPlay();
                        _cur = math.max(0, activeCur - 1);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Iteration',
                value: activeCur.toDouble(),
                min: 0,
                max: math.max(1, maxK).toDouble(),
                divisions: math.max(1, maxK),
                format: (v) => '${v.round()} / $maxK',
                onChanged: maxK == 0
                    ? (_) {}
                    : (v) => setState(() {
                          _stopPlay();
                          _cur = v.round().clamp(0, maxK);
                        }),
              ),
              SimSlider(
                label: 'Speed',
                value: _speed,
                min: 0.5,
                max: 4.0,
                divisions: 7,
                format: (v) => '${v.toStringAsFixed(1)}x',
                onChanged: (v) {
                  setState(() => _speed = v);
                  if (_playing) _startTimer(maxK);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Scenario & Parameter Setup
        _Ma3Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Experimental Scenario',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _presetId,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
                items: ma3Presets
                    .map(
                      (p) => DropdownMenuItem<String>(
                        value: p.id,
                        child: Text(p.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id != null) _pickPreset(id);
                },
              ),
              const SizedBox(height: 8),
              HintBanner(_preset.hint, icon: Icons.lightbulb_outline),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _numField(
                      _x0Ctrl,
                      'Start x0',
                      () => setState(() {
                        _stopPlay();
                        _cur = 0;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(
                      _lrCtrl,
                      'LR (eta)',
                      () => setState(() {
                        _stopPlay();
                        _cur = 0;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(
                      _momCtrl,
                      'Mom (beta)',
                      () => setState(() {
                        _stopPlay();
                        _cur = 0;
                      }),
                    ),
                  ),
                ],
              ),
              if (!valid) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Please enter valid numerical parameters for x0, eta, and beta.',
                  icon: Icons.warning_amber_rounded,
                ),
              ],
              const SizedBox(height: 10),
              SimSlider(
                label: 'LR (eta)',
                value: (lr ?? 0.1).clamp(0.01, 0.9),
                min: 0.01,
                max: 0.9,
                divisions: 89,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() {
                  _stopPlay();
                  _lrCtrl.text = v.toStringAsFixed(2);
                  _cur = 0;
                }),
              ),
              if (isUnstable) ...[
                const SizedBox(height: 4),
                HintBanner(
                  'Warning: eta = ${ma3Fmt(lr, 2)} exceeds local curvature stability limit 2/L ~ ${ma3Fmt(localLimit, 2)}! Run may overshoot or diverge.',
                  icon: Icons.warning_amber_rounded,
                ),
                const SizedBox(height: 4),
              ],
              SimSlider(
                label: 'Beta (mom)',
                value: (momentum ?? 0.0).clamp(0.0, 0.95),
                min: 0.0,
                max: 0.95,
                divisions: 19,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() {
                  _stopPlay();
                  _momCtrl.text = v.toStringAsFixed(2);
                  _cur = 0;
                }),
              ),
              SimSlider(
                label: 'Max Iter',
                value: _maxIter.toDouble(),
                min: 10,
                max: 150,
                divisions: 28,
                format: (v) => '${v.round()}',
                onChanged: (v) => setState(() {
                  _stopPlay();
                  _maxIter = v.round();
                  _cur = 0;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 02: Objective Loss Plot
        SimPanel(
          aspectRatio: 1.75,
          caption: '02 Objective Loss f(x_k) vs Iteration',
          child: CustomPaint(
            painter: _LossPlotPainter(
              steps: steps,
              currentStepIndex: activeCur,
              maxK: maxK,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Notice how momentum can temporarily raise loss while climbing over the ridge before dropping into the global minimum (-1.435).',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: 12),

        // Quick Metrics
        MetricRow([
          Metric('Position x_$activeCur', ma3Fmt(currentStep?.x, 3)),
          Metric('Loss f(x)', ma3Fmt(currentStep?.fx, 3)),
          Metric("Slope f'(x)", ma3Fmt(currentStep?.dfx, 3)),
        ]),
        const SizedBox(height: 10),

        // State & Diagnostic Readout Cards
        _Ma3Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Current Iterate State (Step $activeCur)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _Ma3KvRow("Curvature f''(x)", ma3Fmt(currentStep?.d2fx, 4)),
              _Ma3KvRow('Velocity v', ma3Fmt(currentStep?.v, 4)),
              _Ma3KvRow(
                'Step Size dx',
                currentStep != null && currentStep.nextX != null
                    ? ma3Fmt(currentStep.nextX! - currentStep.x, 4)
                    : '—',
              ),
              _Ma3KvRow(
                'Dist to Global Min',
                currentStep != null
                    ? ma3Fmt(
                        (currentStep.x - ma3CriticalPoints[0].x).abs(),
                        4,
                      )
                    : '—',
              ),
              _Ma3KvRow(
                'Stability Limit 2/L',
                localLimit.isFinite ? ma3Fmt(localLimit, 3) : 'N/A (Concave)',
              ),
              const SizedBox(height: 10),
              Text(
                gdStatusLabel(result.status),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.maroon,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              HintBanner(
                explainGdStatus(result.status, currentStep, lr ?? 0.1),
                icon: Icons.info_outline,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Iteration History Table
        _Ma3Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Iteration History Table',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Position, objective, gradient, curvature, and velocity up to step $activeCur.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 16,
                  headingRowHeight: 36,
                  dataRowMinHeight: 34,
                  dataRowMaxHeight: 42,
                  columns: const [
                    DataColumn(label: Text('k')),
                    DataColumn(label: Text('x_k')),
                    DataColumn(label: Text('f(x_k)')),
                    DataColumn(label: Text("f'(x_k)")),
                    DataColumn(label: Text("f''(x_k)")),
                    DataColumn(label: Text('v_k')),
                    DataColumn(label: Text('Next x')),
                  ],
                  rows: steps.take(activeCur + 1).map((s) {
                    final isCur = s.k == activeCur;
                    return DataRow(
                      color: isCur
                          ? WidgetStateProperty.all(AppColors.blush)
                          : null,
                      cells: [
                        DataCell(Text('${s.k}')),
                        DataCell(Text(ma3Fmt(s.x, 4))),
                        DataCell(Text(ma3Fmt(s.fx, 4))),
                        DataCell(Text(ma3Fmt(s.dfx, 4))),
                        DataCell(Text(ma3Fmt(s.d2fx, 4))),
                        DataCell(Text(ma3Fmt(s.v, 4))),
                        DataCell(Text(ma3Fmt(s.nextX, 4))),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _numField(
    TextEditingController ctrl,
    String label,
    VoidCallback onChanged,
  ) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
      onChanged: (_) => onChanged(),
    );
  }
}

class _Ma3Card extends StatelessWidget {
  final Widget child;
  const _Ma3Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _Ma3Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Ma3Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _Ma3KvRow extends StatelessWidget {
  final String k;
  final String v;

  const _Ma3KvRow(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              k,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PathPlotPainter extends CustomPainter {
  final List<GdStep> steps;
  final int currentStepIndex;

  _PathPlotPainter({
    required this.steps,
    required this.currentStepIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 42.0, mr = 16.0, mt = 24.0, mb = 26.0;
    const x0 = -2.6, x1 = 2.4, y0 = -1.9, y1 = 2.5;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);

    double sx(double x) => ml + ((x - x0) / (x1 - x0)) * pw;
    double sy(double y) => mt + (1 - (y - y0) / (y1 - y0)) * ph;

    // Gridlines & ticks
    final gridP = Paint()
      ..color = const Color(0x2294A3B8)
      ..strokeWidth = 0.7;
    for (final t in ma3NiceTicks(y0, y1, 5)) {
      final py = sy(t);
      canvas.drawLine(Offset(ml, py), Offset(size.width - mr, py), gridP);
      paintLabel(
        canvas,
        t.toStringAsFixed(t == t.roundToDouble() ? 0 : 1),
        Offset(4, py - 6),
        color: Colors.white54,
        size: 10,
      );
    }
    for (final t in ma3NiceTicks(x0, x1, 6)) {
      final px = sx(t);
      canvas.drawLine(Offset(px, mt), Offset(px, size.height - mb), gridP);
      paintLabel(
        canvas,
        t.toStringAsFixed(t == t.roundToDouble() ? 0 : 1),
        Offset(px - 8, size.height - mb + 4),
        color: Colors.white54,
        size: 10,
      );
    }

    // Axes
    final axisP = Paint()
      ..color = const Color(0x8894A3B8)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(ml, sy(0)), Offset(size.width - mr, sy(0)), axisP);
    canvas.drawLine(Offset(sx(0), mt), Offset(sx(0), size.height - mb), axisP);

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(ml, mt, pw, ph));

    // Critical point vertical guides
    for (final cp in ma3CriticalPoints) {
      canvas.drawLine(
        Offset(sx(cp.x), mt),
        Offset(sx(cp.x), size.height - mb),
        Paint()
          ..color = const Color(0x3394A3B8)
          ..strokeWidth = 1.0,
      );
    }

    // Function curve
    final curve = Path();
    for (var i = 0; i <= 200; i++) {
      final x = x0 + (x1 - x0) * i / 200.0;
      final pt = Offset(sx(x), sy(ma3F(x)));
      i == 0 ? curve.moveTo(pt.dx, pt.dy) : curve.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Critical points
    for (final cp in ma3CriticalPoints) {
      final col = switch (cp.type) {
        CriticalPointType.globalMin => const Color(0xFF16A34A),
        CriticalPointType.localMax => const Color(0xFFE11D48),
        CriticalPointType.localMin => const Color(0xFFEA580C),
      };
      final center = Offset(sx(cp.x), sy(cp.fx));
      canvas.drawCircle(
        center,
        cp.type == CriticalPointType.globalMin ? 5.5 : 4.5,
        Paint()..color = col,
      );
      canvas.drawCircle(
        center,
        cp.type == CriticalPointType.globalMin ? 5.5 : 4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // Trajectory
    final validSteps = steps.take(currentStepIndex + 1).toList();
    if (validSteps.length > 1) {
      final path = Path()
        ..moveTo(sx(validSteps.first.x), sy(validSteps.first.fx));
      for (var i = 1; i < validSteps.length; i++) {
        if (validSteps[i].x.isFinite && validSteps[i].fx.isFinite) {
          path.lineTo(sx(validSteps[i].x), sy(validSteps[i].fx));
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFF472B6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    for (var i = 0; i < validSteps.length - 1; i++) {
      final s = validSteps[i];
      if (s.x.isFinite && s.fx.isFinite) {
        canvas.drawCircle(
          Offset(sx(s.x), sy(s.fx)),
          3.0,
          Paint()..color = const Color(0x88F472B6),
        );
      }
    }

    final cur = validSteps.isNotEmpty ? validSteps.last : null;
    if (cur != null && cur.x.isFinite && cur.fx.isFinite) {
      // Tangent line
      const tLen = 0.6;
      canvas.drawLine(
        Offset(sx(cur.x - tLen), sy(cur.fx - cur.dfx * tLen)),
        Offset(sx(cur.x + tLen), sy(cur.fx + cur.dfx * tLen)),
        Paint()
          ..color = const Color(0xFFE11D48)
          ..strokeWidth = 2.0,
      );

      // Current ball
      final ballPos = Offset(sx(cur.x), sy(cur.fx));
      canvas.drawCircle(
        ballPos,
        10.0,
        Paint()..color = const Color(0x44F43F5E),
      );
      canvas.drawCircle(ballPos, 6.0, Paint()..color = const Color(0xFFF43F5E));
      canvas.drawCircle(
        ballPos,
        6.0,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PathPlotPainter oldDelegate) =>
      currentStepIndex != oldDelegate.currentStepIndex ||
      steps.length != oldDelegate.steps.length ||
      (steps.isNotEmpty &&
          oldDelegate.steps.isNotEmpty &&
          steps.first.x != oldDelegate.steps.first.x);
}

class _LossPlotPainter extends CustomPainter {
  final List<GdStep> steps;
  final int currentStepIndex;
  final int maxK;

  _LossPlotPainter({
    required this.steps,
    required this.currentStepIndex,
    required this.maxK,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 46.0, mr = 16.0, mt = 24.0, mb = 24.0;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);
    final xmax = math.max(maxK, 5).toDouble();

    final validVals = steps.map((s) => s.fx).where((v) => v.isFinite).toList();
    final maxLoss = validVals.isNotEmpty
        ? math.min(20.0, math.max(2.0, validVals.reduce(math.max)))
        : 2.0;
    final minLoss = validVals.isNotEmpty
        ? math.min(-1.6, validVals.reduce(math.min))
        : -1.6;
    final yTop = (maxLoss * 2).ceil() / 2.0;
    final yBot = (minLoss * 2).floor() / 2.0;

    double sx(num k) => ml + (k / xmax) * pw;
    double sy(double v) =>
        mt + ((yTop - v.clamp(yBot, yTop)) / (yTop - yBot)) * ph;

    final gridP = Paint()
      ..color = const Color(0x2294A3B8)
      ..strokeWidth = 0.7;
    for (final v in ma3NiceTicks(yBot, yTop, 5)) {
      final py = sy(v);
      canvas.drawLine(Offset(ml, py), Offset(size.width - mr, py), gridP);
      paintLabel(
        canvas,
        v.toStringAsFixed(1),
        Offset(4, py - 6),
        color: Colors.white54,
        size: 9.5,
      );
    }
    for (final k in ma3NiceTicks(0, xmax, 6).where((t) => t == t.roundToDouble())) {
      paintLabel(
        canvas,
        '${k.toInt()}',
        Offset(sx(k) - 4, size.height - mb + 4),
        color: Colors.white54,
        size: 10,
      );
    }

    canvas.drawLine(
      Offset(ml, size.height - mb),
      Offset(size.width - mr, size.height - mb),
      Paint()
        ..color = const Color(0x8894A3B8)
        ..strokeWidth = 1.0,
    );

    // Reference lines: Global min (-1.435) and Local min (-0.588)
    canvas.drawLine(
      Offset(ml, sy(-1.435)),
      Offset(size.width - mr, sy(-1.435)),
      Paint()
        ..color = const Color(0x8816A34A)
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      Offset(ml, sy(-0.588)),
      Offset(size.width - mr, sy(-0.588)),
      Paint()
        ..color = const Color(0x88EA580C)
        ..strokeWidth = 1.2,
    );

    final visible = steps
        .take(currentStepIndex + 1)
        .where((s) => s.fx.isFinite)
        .toList();
    if (visible.length >= 2) {
      final path = Path()
        ..moveTo(sx(visible.first.k), sy(visible.first.fx));
      for (var i = 1; i < visible.length; i++) {
        path.lineTo(sx(visible[i].k), sy(visible[i].fx));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
    for (final s in visible) {
      final isCur = s.k == currentStepIndex;
      canvas.drawCircle(
        Offset(sx(s.k), sy(s.fx)),
        isCur ? 5.0 : 2.8,
        Paint()
          ..color = isCur ? const Color(0xFFF43F5E) : const Color(0xFF38BDF8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LossPlotPainter oldDelegate) =>
      currentStepIndex != oldDelegate.currentStepIndex ||
      steps.length != oldDelegate.steps.length ||
      maxK != oldDelegate.maxK;
}
