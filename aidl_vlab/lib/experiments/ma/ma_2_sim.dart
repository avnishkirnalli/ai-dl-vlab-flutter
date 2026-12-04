import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ma_2_math.dart';

enum _MethodMode { both, bisection, newton }

/// Interactive Bisection & Newton-Raphson simulation for MA-2.
class Ma2Simulation extends StatefulWidget {
  const Ma2Simulation({super.key});

  @override
  State<Ma2Simulation> createState() => _Ma2SimulationState();
}

class _Ma2SimulationState extends State<Ma2Simulation> {
  String _presetId = ma2Presets.first.id;
  late final TextEditingController _aCtrl;
  late final TextEditingController _bCtrl;
  late final TextEditingController _x0Ctrl;

  int _tolExp = 6;
  _MethodMode _method = _MethodMode.both;
  int _stepIndex = 0;
  bool _playing = false;
  double _speed = 1.5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final p = ma2Presets.first;
    _aCtrl = TextEditingController(text: '${p.a}');
    _bCtrl = TextEditingController(text: '${p.b}');
    _x0Ctrl = TextEditingController(text: '${p.x0}');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _aCtrl.dispose();
    _bCtrl.dispose();
    _x0Ctrl.dispose();
    super.dispose();
  }

  Ma2Preset get _preset => ma2Presets.firstWhere(
        (p) => p.id == _presetId,
        orElse: () => ma2Presets.first,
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
    final p = ma2Presets.firstWhere(
      (q) => q.id == id,
      orElse: () => ma2Presets.first,
    );
    _stopPlay();
    setState(() {
      _presetId = p.id;
      _aCtrl.text = '${p.a}';
      _bCtrl.text = '${p.b}';
      _x0Ctrl.text = '${p.x0}';
      _stepIndex = 0;
    });
  }

  void _togglePlay(int maxN) {
    if (_playing) {
      setState(() => _stopPlay());
      return;
    }
    if (maxN == 0) return;
    setState(() {
      if (_stepIndex >= maxN) _stepIndex = 0;
      _playing = true;
    });
    _startTimer(maxN);
  }

  void _startTimer(int maxN) {
    _timer?.cancel();
    final periodMs = (1000 / _speed).round().clamp(150, 3000);
    _timer = Timer.periodic(Duration(milliseconds: periodMs), (_) {
      if (!mounted) {
        _stopPlay();
        return;
      }
      setState(() {
        if (_stepIndex >= maxN) {
          _stopPlay();
        } else {
          _stepIndex++;
          if (_stepIndex >= maxN) _stopPlay();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final preset = _preset;
    final a = _parse(_aCtrl.text);
    final b = _parse(_bCtrl.text);
    final x0 = _parse(_x0Ctrl.text);
    final valid = a != null && b != null && x0 != null;
    final tol = math.pow(10, -_tolExp).toDouble();

    final bis = valid ? bisection(preset, a, b, tol) : null;
    final newt = valid ? newton(preset, x0, tol) : null;

    final showB = _method != _MethodMode.newton;
    final showN = _method != _MethodMode.bisection;
    final lastB = bis?.steps.length ?? 0;
    final lastN = newt != null && newt.steps.isNotEmpty
        ? newt.steps.length - 1
        : 0;
    final maxN = math.max(showB ? lastB : 0, showN ? lastN : 0);
    final cur = _stepIndex.clamp(0, maxN);
    final nB = math.min(cur, lastB);
    final nN = math.min(cur, lastN);

    final bSteps = bis?.steps ?? const <BisectionStep>[];
    final nSteps = newt?.steps ?? const <NewtonStep>[];
    final sB = nB > 0 ? bSteps[nB - 1] : null;
    final sN = nSteps.isNotEmpty ? nSteps[nN] : null;

    final lo = sB?.na ?? (valid ? math.min(a, b) : preset.a);
    final hi = sB?.nb ?? (valid ? math.max(a, b) : preset.b);
    final doneB = bis != null && cur >= lastB;
    final doneN = newt != null && cur >= lastN;

    String dig(double? e) =>
        e == null ? '—' : '~ ${digitsOfAccuracy(e).toStringAsFixed(1)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 01: Function & Iterates Plot
        SimPanel(
          aspectRatio: 1.45,
          caption: '01 Function & Iterates',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  if (!showN || !valid) return;
                  const ml = 42.0, mr = 14.0;
                  final pw = size.width - ml - mr;
                  if (pw <= 0) return;
                  final frac = (details.localPosition.dx - ml) / pw;
                  if (frac < 0 || frac > 1) return;
                  final pickedX =
                      preset.xMin + frac * (preset.xMax - preset.xMin);
                  final rounded = (pickedX * 1000).round() / 1000.0;
                  _stopPlay();
                  setState(() {
                    _x0Ctrl.text = '$rounded';
                    _stepIndex = 0;
                  });
                },
                child: CustomPaint(
                  size: size,
                  painter: _FunctionPlotPainter(
                    preset: preset,
                    a: valid ? a : preset.a,
                    b: valid ? b : preset.b,
                    showB: showB && valid,
                    showN: showN && valid,
                    bis: bSteps.take(nB).toList(),
                    newt: nSteps.take(nN + 1).toList(),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Legend for Plot 01
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            const _Ma2Legend(color: Color(0xFF38BDF8), label: 'f(x)'),
            const _Ma2Legend(color: Color(0xFF22C55E), label: 'True root'),
            if (showN) ...[
              const _Ma2Legend(color: Color(0xFFF59E0B), label: 'Guess / Tangent'),
              const _Ma2Legend(color: Color(0xFFF97316), label: 'Next guess'),
            ],
            if (showB) ...[
              const _Ma2Legend(color: Color(0xFF818CF8), label: 'Bracket [a,b]'),
              const _Ma2Legend(color: Color(0xFFA855F7), label: 'Midpoint c'),
            ],
          ],
        ),
        if (showN) ...[
          const SizedBox(height: 4),
          Text(
            'Tip: Tap anywhere on the function graph to set the Newton-Raphson start point x0.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
        ],
        const SizedBox(height: 12),

        // Playback Controls
        _Ma2Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SimControls(
                running: _playing,
                playLabel: cur >= maxN && maxN > 0 ? 'Replay' : 'Play',
                onPlay: maxN == 0 ? null : () => _togglePlay(maxN),
                onStep: cur >= maxN
                    ? null
                    : () => setState(() {
                          _stopPlay();
                          _stepIndex = math.min(cur + 1, maxN);
                        }),
                onReset: () => setState(() {
                  _stopPlay();
                  _stepIndex = 0;
                }),
                extra: [
                  if (cur > 0)
                    SimButton(
                      icon: Icons.skip_previous_rounded,
                      label: 'Back',
                      onTap: () => setState(() {
                        _stopPlay();
                        _stepIndex = math.max(cur - 1, 0);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Iteration',
                value: cur.toDouble(),
                min: 0,
                max: math.max(1, maxN).toDouble(),
                divisions: math.max(1, maxN),
                format: (v) => '${v.round()} / $maxN',
                onChanged: maxN == 0
                    ? (_) {}
                    : (v) => setState(() {
                          _stopPlay();
                          _stepIndex = v.round().clamp(0, maxN);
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
                  if (_playing) _startTimer(maxN);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Setup Controls: Equation, a, b, x0, tolerance, method
        _Ma2Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Equation',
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
                items: ma2Presets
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
              HintBanner(preset.hint, icon: Icons.lightbulb_outline),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _numField(
                      _aCtrl,
                      'Bisection a',
                      () => setState(() {
                        _stopPlay();
                        _stepIndex = 0;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(
                      _bCtrl,
                      'Bisection b',
                      () => setState(() {
                        _stopPlay();
                        _stepIndex = 0;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(
                      _x0Ctrl,
                      'Newton x0',
                      () => setState(() {
                        _stopPlay();
                        _stepIndex = 0;
                      }),
                    ),
                  ),
                ],
              ),
              if (!valid) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Enter a valid number in every field (a, b, x0).',
                  icon: Icons.warning_amber_rounded,
                ),
              ],
              const SizedBox(height: 10),
              SimSlider(
                label: 'Tolerance',
                value: _tolExp.toDouble(),
                min: 1,
                max: 16,
                divisions: 15,
                format: (v) => '1e-${v.round()}',
                onChanged: (v) => setState(() {
                  _stopPlay();
                  _tolExp = v.round();
                  _stepIndex = 0;
                }),
              ),
              Text(
                _tolExp >= 16
                    ? 'Below double-precision resolution (~2.2e-16): the error curve flattens at the hardware floor.'
                    : 'Stops when the step is smaller than the tolerance.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 10),
              Text('Show Method', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentPicker<_MethodMode>(
                value: _method,
                items: const [
                  (_MethodMode.both, 'Both', null),
                  (_MethodMode.bisection, 'Bisection', null),
                  (_MethodMode.newton, 'Newton-Raphson', null),
                ],
                onChanged: (m) => setState(() {
                  _stopPlay();
                  _method = m;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 02: Error Convergence Plot
        SimPanel(
          aspectRatio: 1.75,
          caption: '02 Error Convergence (log10 |x_n - root|)',
          child: CustomPaint(
            painter: _ErrorPlotPainter(
              bis: bSteps,
              newt: nSteps,
              nB: nB,
              nN: nN,
              showB: showB,
              showN: showN,
              cur: cur,
              maxN: maxN,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            if (showB)
              const _Ma2Legend(
                color: Color(0xFF818CF8),
                label: 'Bisection (linear)',
              ),
            if (showN)
              const _Ma2Legend(
                color: Color(0xFFF59E0B),
                label: 'Newton-Raphson (quadratic)',
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Readout Cards
        if (showB) ...[
          _Ma2Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Bisection Readout',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _KvRow('Midpoint c', sB != null ? fmtVal(sB.c, 8) : '—'),
                _KvRow('Interval', '[${fmtVal(lo, 5)}, ${fmtVal(hi, 5)}]'),
                _KvRow(
                  'Width = (b-a)/2^n',
                  bis != null && bis.status != RootStatus.noBracket
                      ? fmtErr(hi - lo)
                      : '—',
                ),
                _KvRow('Error', fmtErr(sB?.err)),
                _KvRow('Correct digits', dig(sB?.err)),
                const SizedBox(height: 8),
                HintBanner(
                  '${doneB ? rootStatusLabel(bis.status) : 'Step $nB of $lastB'}. '
                  '${doneB ? explainRootStatus(isBisection: true, status: bis.status, count: lastB, presetId: preset.id) : ''}',
                  icon: Icons.info_outline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (showN && sN != null) ...[
          _Ma2Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Newton-Raphson Readout',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  newtonStepStory(
                    sN,
                    nN,
                    doneN,
                    newt?.status ?? RootStatus.maxIter,
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                ),
                const SizedBox(height: 8),
                _KvRow('x_$nN', fmtVal(sN.x, 8)),
                _KvRow('f(x_$nN)', fmtVal(sN.fx, 6)),
                _KvRow("f'(x_$nN)", fmtVal(sN.dfx, 6)),
                _KvRow('Error', fmtErr(sN.err)),
                _KvRow('Correct digits', dig(sN.err)),
                const SizedBox(height: 8),
                HintBanner(
                  '${doneN ? rootStatusLabel(newt.status) : 'Step $nN of $lastN'}. '
                  '${doneN ? explainRootStatus(isBisection: false, status: newt.status, count: lastN, lastX: sN.x, presetId: preset.id) : ''}',
                  icon: Icons.info_outline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Step Table
        _Ma2Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Step Table',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'One row per iteration up to step $cur.',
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
                  columns: [
                    const DataColumn(label: Text('n')),
                    if (showB) ...[
                      const DataColumn(label: Text('a')),
                      const DataColumn(label: Text('b')),
                      const DataColumn(label: Text('c')),
                      const DataColumn(label: Text('B err')),
                    ],
                    if (showN) ...[
                      const DataColumn(label: Text('x_n')),
                      const DataColumn(label: Text('f(x_n)')),
                      const DataColumn(label: Text('N err')),
                    ],
                  ],
                  rows: List.generate(cur + 1, (i) {
                    final bs = i == 0
                        ? null
                        : (i - 1 < bSteps.length ? bSteps[i - 1] : null);
                    final ns = i < nSteps.length ? nSteps[i] : null;
                    final isCur = i == cur;
                    return DataRow(
                      color: isCur
                          ? WidgetStateProperty.all(AppColors.blush)
                          : null,
                      cells: [
                        DataCell(Text('$i')),
                        if (showB) ...[
                          DataCell(
                            Text(
                              i == 0
                                  ? fmtVal(valid ? math.min(a, b) : preset.a, 4)
                                  : fmtVal(bs?.a, 4),
                            ),
                          ),
                          DataCell(
                            Text(
                              i == 0
                                  ? fmtVal(valid ? math.max(a, b) : preset.b, 4)
                                  : fmtVal(bs?.b, 4),
                            ),
                          ),
                          DataCell(Text(i == 0 ? '—' : fmtVal(bs?.c, 5))),
                          DataCell(Text(i == 0 ? '—' : fmtErr(bs?.err))),
                        ],
                        if (showN) ...[
                          DataCell(Text(fmtVal(ns?.x, 5))),
                          DataCell(Text(fmtVal(ns?.fx, 4))),
                          DataCell(Text(fmtErr(ns?.err))),
                        ],
                      ],
                    );
                  }),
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

class _Ma2Card extends StatelessWidget {
  final Widget child;
  const _Ma2Card({required this.child});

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

class _Ma2Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Ma2Legend({required this.color, required this.label});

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

class _KvRow extends StatelessWidget {
  final String k;
  final String v;

  const _KvRow(this.k, this.v);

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

class _FunctionPlotPainter extends CustomPainter {
  final Ma2Preset preset;
  final double a;
  final double b;
  final bool showB;
  final bool showN;
  final List<BisectionStep> bis;
  final List<NewtonStep> newt;

  _FunctionPlotPainter({
    required this.preset,
    required this.a,
    required this.b,
    required this.showB,
    required this.showN,
    required this.bis,
    required this.newt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 42.0, mr = 14.0, mt = 24.0, mb = 26.0;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);
    final x0 = preset.xMin, x1 = preset.xMax;
    final y0 = preset.yMin, y1 = preset.yMax;

    double sx(double x) => ml + ((x - x0) / (x1 - x0)) * pw;
    double sy(double y) => mt + (1 - (y - y0) / (y1 - y0)) * ph;
    bool inX(double x) => x >= x0 && x <= x1;

    // Gridlines & ticks
    final gridP = Paint()
      ..color = const Color(0x2294A3B8)
      ..strokeWidth = 0.7;
    for (final t in niceTicks(y0, y1, 5)) {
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
    for (final t in niceTicks(x0, x1, 6)) {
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
    final yAxis = sy(0.0.clamp(y0, y1));
    final axisP = Paint()
      ..color = const Color(0x8894A3B8)
      ..strokeWidth = 1.1;
    canvas.drawLine(Offset(ml, yAxis), Offset(size.width - mr, yAxis), axisP);
    if (inX(0)) {
      canvas.drawLine(Offset(sx(0), mt), Offset(sx(0), size.height - mb), axisP);
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(ml, mt, pw, ph));

    // True root line
    final rx = sx(preset.root);
    canvas.drawLine(
      Offset(rx, mt),
      Offset(rx, size.height - mb),
      Paint()
        ..color = const Color(0xAA22C55E)
        ..strokeWidth = 1.4,
    );

    // Bisection interval & midpoint
    final lastB = bis.isNotEmpty ? bis.last : null;
    final lo = lastB?.na ?? math.min(a, b);
    final hi = lastB?.nb ?? math.max(a, b);
    if (showB) {
      if (lastB != null) {
        canvas.drawRect(
          Rect.fromLTWH(
            sx(lastB.a),
            mt,
            (sx(lastB.b) - sx(lastB.a)).abs(),
            ph,
          ),
          Paint()..color = const Color(0x18818CF8),
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(
          sx(lo),
          mt,
          math.max(2.0, sx(hi) - sx(lo)),
          ph,
        ),
        Paint()..color = const Color(0x33818CF8),
      );
      if (lastB != null) {
        canvas.drawLine(
          Offset(sx(lastB.c), mt),
          Offset(sx(lastB.c), size.height - mb),
          Paint()
            ..color = const Color(0xFFA855F7)
            ..strokeWidth = 1.6,
        );
      }
    }

    // Curve f(x)
    final path = Path();
    for (var i = 0; i <= 200; i++) {
      final x = x0 + (x1 - x0) * i / 200.0;
      final pt = Offset(sx(x), sy(preset.f(x)));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Bisection endpoint dots
    if (showB) {
      canvas.drawCircle(
        Offset(sx(lo), sy(preset.f(lo))),
        4.5,
        Paint()..color = const Color(0xFF818CF8),
      );
      canvas.drawCircle(
        Offset(sx(hi), sy(preset.f(hi))),
        4.5,
        Paint()..color = const Color(0xFF818CF8),
      );
    }

    // Newton-Raphson tangent & markers
    final cn = newt.isNotEmpty ? newt.last : null;
    if (showN && cn != null) {
      for (final s in newt) {
        canvas.drawCircle(
          Offset(sx(s.x), yAxis),
          3.0,
          Paint()..color = const Color(0x99F59E0B),
        );
      }
      canvas.drawLine(
        Offset(sx(cn.x), yAxis),
        Offset(sx(cn.x), sy(cn.fx)),
        Paint()
          ..color = const Color(0x88F59E0B)
          ..strokeWidth = 1.2,
      );
      if (cn.dfx.isFinite) {
        canvas.drawLine(
          Offset(sx(x0), sy(cn.fx + cn.dfx * (x0 - cn.x))),
          Offset(sx(x1), sy(cn.fx + cn.dfx * (x1 - cn.x))),
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..strokeWidth = 1.8,
        );
      }
      canvas.drawCircle(
        Offset(sx(cn.x), sy(cn.fx)),
        5.0,
        Paint()..color = const Color(0xFFF59E0B),
      );
      if (cn.next != null) {
        final nx = sx(cn.next!);
        final tri = Path()
          ..moveTo(nx, yAxis - 8)
          ..lineTo(nx - 6, yAxis + 4)
          ..lineTo(nx + 6, yAxis + 4)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFFF97316));
      }
    }

    canvas.restore();

    paintLabel(
      canvas,
      'root',
      Offset(math.min(rx + 4, size.width - 42), mt + 2),
      color: const Color(0xFF22C55E),
      size: 10,
      weight: FontWeight.w700,
    );
  }

  @override
  bool shouldRepaint(covariant _FunctionPlotPainter oldDelegate) =>
      preset.id != oldDelegate.preset.id ||
      a != oldDelegate.a ||
      b != oldDelegate.b ||
      showB != oldDelegate.showB ||
      showN != oldDelegate.showN ||
      bis.length != oldDelegate.bis.length ||
      newt.length != oldDelegate.newt.length;
}

class _ErrorPlotPainter extends CustomPainter {
  final List<BisectionStep> bis;
  final List<NewtonStep> newt;
  final int nB;
  final int nN;
  final bool showB;
  final bool showN;
  final int cur;
  final int maxN;

  _ErrorPlotPainter({
    required this.bis,
    required this.newt,
    required this.nB,
    required this.nN,
    required this.showB,
    required this.showN,
    required this.cur,
    required this.maxN,
  });

  double _lg(double e) => math.log(math.max(e, 1e-17)) / math.ln10;

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 44.0, mr = 14.0, mt = 24.0, mb = 24.0;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);
    final xmax = math.max(maxN, 4).toDouble();

    final all = <double>[
      if (showB) ...bis.map((s) => _lg(s.err)),
      if (showN) ...newt.map((s) => _lg(s.err)),
    ];
    final yTop = all.isEmpty
        ? 1.0
        : math.max(1.0, all.reduce(math.max).ceilToDouble());
    const yBot = -17.0;

    double sx(num n) => ml + (n / xmax) * pw;
    double sy(double v) => mt + ((yTop - v) / (yTop - yBot)) * ph;

    final gridP = Paint()
      ..color = const Color(0x2294A3B8)
      ..strokeWidth = 0.7;
    for (var v = -16; v <= yTop; v += 4) {
      final py = sy(v.toDouble());
      canvas.drawLine(Offset(ml, py), Offset(size.width - mr, py), gridP);
      paintLabel(
        canvas,
        '1e$v',
        Offset(4, py - 6),
        color: Colors.white54,
        size: 9.5,
      );
    }
    for (final t in niceTicks(0, xmax, 6).where((t) => t == t.roundToDouble())) {
      paintLabel(
        canvas,
        '${t.toInt()}',
        Offset(sx(t) - 4, size.height - mb + 4),
        color: Colors.white54,
        size: 10,
      );
    }

    // Bottom axis
    canvas.drawLine(
      Offset(ml, size.height - mb),
      Offset(size.width - mr, size.height - mb),
      Paint()
        ..color = const Color(0x8894A3B8)
        ..strokeWidth = 1.0,
    );

    // Double precision limit
    final limitY = sy(math.log(2.2e-16) / math.ln10);
    canvas.drawLine(
      Offset(ml, limitY),
      Offset(size.width - mr, limitY),
      Paint()
        ..color = const Color(0x55F43F5E)
        ..strokeWidth = 1.0,
    );

    // Current iteration cursor
    final cx = sx(math.min(cur.toDouble(), xmax));
    canvas.drawLine(
      Offset(cx, mt),
      Offset(cx, size.height - mb),
      Paint()
        ..color = Colors.white30
        ..strokeWidth = 1.2,
    );

    // Bisection series
    if (showB && nB > 0) {
      final pts = bis.take(nB).map((s) => Offset(sx(s.n), sy(_lg(s.err)))).toList();
      _drawSeries(canvas, pts, const Color(0xFF818CF8), square: true);
    }

    // Newton series
    if (showN && newt.isNotEmpty) {
      final pts = newt
          .take(nN + 1)
          .map((s) => Offset(sx(s.n), sy(_lg(s.err))))
          .toList();
      _drawSeries(canvas, pts, const Color(0xFFF59E0B), square: false);
    }
  }

  void _drawSeries(
    Canvas canvas,
    List<Offset> pts,
    Color color, {
    required bool square,
  }) {
    if (pts.length >= 2) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
    final fill = Paint()..color = color;
    for (final p in pts) {
      if (square) {
        canvas.drawRect(
          Rect.fromCenter(center: p, width: 6.5, height: 6.5),
          fill,
        );
      } else {
        canvas.drawCircle(p, 3.8, fill);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ErrorPlotPainter oldDelegate) =>
      nB != oldDelegate.nB ||
      nN != oldDelegate.nN ||
      showB != oldDelegate.showB ||
      showN != oldDelegate.showN ||
      cur != oldDelegate.cur ||
      maxN != oldDelegate.maxN;
}
