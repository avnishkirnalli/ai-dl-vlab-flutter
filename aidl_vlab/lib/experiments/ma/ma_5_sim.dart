import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ma_5_math.dart';

const List<Color> _pathColors = [
  Color(0xFF2563EB),
  Color(0xFF0F766E),
  Color(0xFF9333EA),
  Color(0xFFD97706),
  Color(0xFFDC2626),
];

/// Interactive 2D Convex & Non-Convex Optimization simulation for MA-5.
class Ma5Simulation extends StatefulWidget {
  const Ma5Simulation({super.key});

  @override
  State<Ma5Simulation> createState() => _Ma5SimulationState();
}

class _Ma5SimulationState extends State<Ma5Simulation> {
  LandscapeId _landscapeId = LandscapeId.bowl;
  OptimizerId _optimizer = OptimizerId.gd;

  Point2 _start = defaultStart(LandscapeId.bowl);
  late final TextEditingController _sxCtrl;
  late final TextEditingController _syCtrl;
  late final TextEditingController _lrCtrl;
  late final TextEditingController _b1Ctrl;
  late final TextEditingController _b2Ctrl;

  double _lr = ma5LearningRateDefaults[LandscapeId.bowl]!;
  double _momentum = 0.9;
  double _beta1 = 0.9;
  double _beta2 = 0.999;
  int _maxIterations = 250;
  double _speed = 2.0;
  bool _compareStarts = false;
  int _iteration = 0;
  bool _playing = false;
  Timer? _timer;

  late _SurfaceGrid _cachedSurface;
  LandscapeId? _cachedSurfaceId;

  @override
  void initState() {
    super.initState();
    _sxCtrl = TextEditingController(text: ma5Fmt(_start.x, 3));
    _syCtrl = TextEditingController(text: ma5Fmt(_start.y, 3));
    _lrCtrl = TextEditingController(text: '$_lr');
    _b1Ctrl = TextEditingController(text: '0.9');
    _b2Ctrl = TextEditingController(text: '0.999');
    _ensureSurface();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sxCtrl.dispose();
    _syCtrl.dispose();
    _lrCtrl.dispose();
    _b1Ctrl.dispose();
    _b2Ctrl.dispose();
    super.dispose();
  }

  void _ensureSurface() {
    if (_cachedSurfaceId == _landscapeId) return;
    _cachedSurfaceId = _landscapeId;
    _cachedSurface = _SurfaceGrid.build(ma5Landscapes[_landscapeId]!);
  }

  double? _parseFinite(String s) {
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

  void _resetProgress() {
    setState(() {
      _stopPlay();
      _iteration = 0;
    });
  }

  void _chooseLandscape(LandscapeId id) {
    final nextStart = defaultStart(id);
    final nextLr = ma5LearningRateDefaults[id]!;
    _stopPlay();
    setState(() {
      _landscapeId = id;
      _start = nextStart;
      _sxCtrl.text = ma5Fmt(nextStart.x, 3);
      _syCtrl.text = ma5Fmt(nextStart.y, 3);
      _lr = nextLr;
      _lrCtrl.text = '$nextLr';
      _iteration = 0;
      _ensureSurface();
    });
  }

  void _updateStartAxis(bool isX, String raw) {
    final n = _parseFinite(raw);
    if (n != null) {
      final candidate = isX ? Point2(n, _start.y) : Point2(_start.x, n);
      final bounded = clampStart(_landscapeId, candidate);
      _start = bounded;
    }
    _resetProgress();
  }

  void _pickStart(Point2 p) {
    final bounded = clampStart(_landscapeId, p);
    _stopPlay();
    setState(() {
      _start = bounded;
      _sxCtrl.text = ma5Fmt(bounded.x, 3);
      _syCtrl.text = ma5Fmt(bounded.y, 3);
      _iteration = 0;
    });
  }

  void _togglePlay(int longest) {
    if (_playing) {
      setState(() => _stopPlay());
      return;
    }
    if (longest == 0) return;
    setState(() {
      if (_iteration >= longest) _iteration = 0;
      _playing = true;
    });
    _startTimer(longest);
  }

  void _startTimer(int longest) {
    _timer?.cancel();
    final ms = (1000 / _speed).round().clamp(100, 3000);
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) {
      if (!mounted) {
        _stopPlay();
        return;
      }
      setState(() {
        if (_iteration >= longest) {
          _stopPlay();
        } else {
          _iteration++;
          if (_iteration >= longest) _stopPlay();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    _ensureSurface();
    final landscape = ma5Landscapes[_landscapeId]!;
    final starts = _compareStarts
        ? comparisonStarts(_landscapeId, _start)
        : <Point2>[_start];
    final trajectories = starts
        .map(
          (p) => optimise2D(
            landscape,
            p,
            _optimizer,
            learningRate: _lr,
            maxIterations: _maxIterations,
            momentum: _momentum,
            beta1: _beta1,
            beta2: _beta2,
          ),
        )
        .toList();

    final longest = trajectories.isEmpty
        ? 0
        : trajectories
            .map((t) => math.max(0, t.points.length - 1))
            .reduce(math.max);
    final iter = _iteration.clamp(0, longest);
    final primary = trajectories.isNotEmpty ? trajectories.first : null;
    final primaryStep = primary != null && primary.points.isNotEmpty
        ? primary.points[math.min(iter, primary.points.length - 1)]
        : null;
    final atEnd = iter >= longest;

    final startValid =
        _parseFinite(_sxCtrl.text) != null && _parseFinite(_syCtrl.text) != null;
    final lrVal = _parseFinite(_lrCtrl.text);
    final lrValid = lrVal != null && lrVal >= 0.0005 && lrVal <= 0.5;
    final b1Val = _parseFinite(_b1Ctrl.text);
    final b2Val = _parseFinite(_b2Ctrl.text);
    final adamValid = _optimizer != OptimizerId.adam ||
        (b1Val != null &&
            b1Val >= 0 &&
            b1Val < 1 &&
            b2Val != null &&
            b2Val >= 0 &&
            b2Val < 1);
    final controlsValid = startValid && lrValid && adamValid;

    final bestKnown = landscape.globalMinimum;
    final minDist = (bestKnown != null && primaryStep != null)
        ? math.sqrt(
            math.pow(primaryStep.x - bestKnown.x, 2) +
                math.pow(primaryStep.y - bestKnown.y, 2),
          )
        : null;
    final nearGlobal = minDist != null && minDist < 0.05;

    final eqText = switch (_optimizer) {
      OptimizerId.gd => 'theta_{t+1} = theta_t - alpha * grad f(theta_t)',
      OptimizerId.momentum =>
        'm_t = beta * m_{t-1} + grad f(theta_t),  theta_{t+1} = theta_t - alpha * m_t',
      OptimizerId.adam =>
        'm_hat = m_t/(1-b1^t), v_hat = v_t/(1-b2^t), theta_{t+1} = theta_t - alpha * m_hat/(sqrt(v_hat)+eps)',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 01: Contour Plot
        SimPanel(
          aspectRatio: 1.25,
          caption: '01 Loss Landscape & Optimizer Paths',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  const ml = 40.0, mr = 14.0, mt = 24.0, mb = 28.0;
                  final pw = size.width - ml - mr;
                  final ph = size.height - mt - mb;
                  if (pw <= 0 || ph <= 0) return;
                  final fx = (details.localPosition.dx - ml) / pw;
                  final fy = (details.localPosition.dy - mt) / ph;
                  if (fx < 0 || fx > 1 || fy < 0 || fy > 1) return;
                  final x =
                      landscape.xMin + fx * (landscape.xMax - landscape.xMin);
                  final y =
                      landscape.yMax - fy * (landscape.yMax - landscape.yMin);
                  _pickStart(
                    Point2(
                      double.parse(x.toStringAsFixed(3)),
                      double.parse(y.toStringAsFixed(3)),
                    ),
                  );
                },
                child: CustomPaint(
                  size: size,
                  painter: _ContourPainter(
                    landscape: landscape,
                    surface: _cachedSurface,
                    trajectories: trajectories,
                    activeIteration: iter,
                    start: _start,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Legend
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            const _Ma5Legend(color: Color(0xFF0F172A), label: 'Start point'),
            const _Ma5Legend(color: Color(0xFF2563EB), label: 'Current run'),
            if (_compareStarts)
              const _Ma5Legend(
                color: Color(0xFF9333EA),
                label: 'Additional starts',
              ),
            if (bestKnown != null)
              const _Ma5Legend(
                color: Color(0xFF16A34A),
                label: 'Global minimum',
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tap anywhere on the contour plot to move the starting point.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: 12),

        // Playback Controls
        _Ma5Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SimControls(
                running: _playing,
                playLabel: atEnd ? 'Run again' : 'Run',
                onPlay: controlsValid && longest > 0
                    ? () => _togglePlay(longest)
                    : null,
                onStep: !atEnd && controlsValid
                    ? () => setState(() {
                          _stopPlay();
                          _iteration = math.min(iter + 1, longest);
                        })
                    : null,
                onReset: _resetProgress,
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Iteration',
                value: iter.toDouble(),
                min: 0,
                max: math.max(1, longest).toDouble(),
                divisions: math.max(1, longest),
                format: (v) => '${v.round()} / $longest',
                onChanged: longest == 0
                    ? (_) {}
                    : (v) => setState(() {
                          _stopPlay();
                          _iteration = v.round().clamp(0, longest);
                        }),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    'Playback speed',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<double>(
                      initialValue: _speed,
                      isExpanded: true,
                      isDense: true,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 0.5, child: Text('0.5 updates/s')),
                        DropdownMenuItem(value: 1.0, child: Text('1 update/s')),
                        DropdownMenuItem(value: 2.0, child: Text('2 updates/s')),
                        DropdownMenuItem(value: 4.0, child: Text('4 updates/s')),
                        DropdownMenuItem(value: 8.0, child: Text('8 updates/s')),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _speed = v);
                        if (_playing) _startTimer(longest);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Experiment Setup
        _Ma5Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Objective Function',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<LandscapeId>(
                initialValue: _landscapeId,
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
                items: ma5Landscapes.values
                    .map(
                      (l) => DropdownMenuItem<LandscapeId>(
                        value: l.id,
                        child: Text(l.label, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id != null) _chooseLandscape(id);
                },
              ),
              const SizedBox(height: 8),
              HintBanner(landscape.description, icon: Icons.terrain_rounded),
              const SizedBox(height: 12),

              Text('Optimizer', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentPicker<OptimizerId>(
                value: _optimizer,
                items: const [
                  (OptimizerId.gd, 'Gradient descent', null),
                  (OptimizerId.momentum, 'Momentum', null),
                  (OptimizerId.adam, 'Adam', null),
                ],
                onChanged: (opt) {
                  _stopPlay();
                  setState(() {
                    _optimizer = opt;
                    _iteration = 0;
                  });
                },
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  eqText,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.maroon,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _numField(
                      _sxCtrl,
                      'Start x',
                      (raw) => _updateStartAxis(true, raw),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(
                      _syCtrl,
                      'Start y',
                      (raw) => _updateStartAxis(false, raw),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(
                      _lrCtrl,
                      'LR alpha',
                      (raw) {
                        final n = _parseFinite(raw);
                        if (n != null && n >= 0.0005 && n <= 0.5) {
                          _lr = n;
                        }
                        _resetProgress();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'LR (alpha)',
                value: _lr.clamp(0.0005, 0.5),
                min: 0.0005,
                max: 0.5,
                divisions: 100,
                format: (v) => v.toStringAsFixed(3),
                onChanged: (v) => setState(() {
                  _stopPlay();
                  _lr = double.parse(v.toStringAsFixed(4));
                  _lrCtrl.text = '$_lr';
                  _iteration = 0;
                }),
              ),
              if (_optimizer == OptimizerId.momentum)
                SimSlider(
                  label: 'Momentum',
                  value: _momentum,
                  min: 0.0,
                  max: 0.99,
                  divisions: 99,
                  format: (v) => v.toStringAsFixed(2),
                  onChanged: (v) => setState(() {
                    _stopPlay();
                    _momentum = v;
                    _iteration = 0;
                  }),
                ),
              if (_optimizer == OptimizerId.adam) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: _numField(
                        _b1Ctrl,
                        'beta1',
                        (raw) {
                          final n = _parseFinite(raw);
                          if (n != null && n >= 0 && n < 1) _beta1 = n;
                          _resetProgress();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _numField(
                        _b2Ctrl,
                        'beta2',
                        (raw) {
                          final n = _parseFinite(raw);
                          if (n != null && n >= 0 && n < 1) _beta2 = n;
                          _resetProgress();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              SimSlider(
                label: 'Max Iter',
                value: _maxIterations.toDouble(),
                min: 50,
                max: 500,
                divisions: 18,
                format: (v) => '${v.round()}',
                onChanged: (v) => setState(() {
                  _stopPlay();
                  _maxIterations = v.round();
                  _iteration = 0;
                }),
              ),
              const SizedBox(height: 6),
              Wrap(
                children: [
                  FilterChip(
                    label: const Text('Compare 5 starting points'),
                    selected: _compareStarts,
                    onSelected: (v) => setState(() {
                      _stopPlay();
                      _compareStarts = v;
                      _iteration = 0;
                    }),
                  ),
                ],
              ),
              if (!controlsValid) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Keep start coordinates finite, LR in [0.0005, 0.5], and Adam betas in [0, 1).',
                  icon: Icons.warning_amber_rounded,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 02: Loss Plot
        SimPanel(
          aspectRatio: 1.75,
          caption: '02 Objective f(x, y) vs Iteration',
          child: CustomPaint(
            painter: _Ma5LossPainter(
              trajectories: trajectories,
              activeIteration: iter,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Metrics & Run Results
        MetricRow([
          Metric('x', ma5Fmt(primaryStep?.x, 4)),
          Metric('y', ma5Fmt(primaryStep?.y, 4)),
        ]),
        const SizedBox(height: 8),
        MetricRow([
          Metric('f(x, y)', ma5Fmt(primaryStep?.loss, 4)),
          Metric('||grad||', ma5Fmt(primaryStep?.gradNorm, 4)),
        ]),
        const SizedBox(height: 10),
        _Ma5Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                atEnd && primary != null
                    ? optimizerStatusLabel(primary.status)
                    : 'At iteration $iter of $longest',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.maroon,
                    ),
              ),
              if (atEnd && primary != null) ...[
                const SizedBox(height: 6),
                Text(
                  '${primary.message}'
                  '${nearGlobal ? ' Close to the known global minimum.' : (bestKnown != null && primary.status == OptimizerStatus.converged ? ' Distance to global min: ${ma5Fmt(minDist, 4)}.' : '')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.4,
                      ),
                ),
              ],
              if (_landscapeId == LandscapeId.saddle) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Saddle surface is unbounded below: gradient descent can keep moving downhill forever; the origin has zero gradient but is not a minimum.',
                  icon: Icons.info_outline,
                ),
              ],
              if (_compareStarts) ...[
                const SizedBox(height: 12),
                Text(
                  '5-Start Comparison',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 16,
                    headingRowHeight: 34,
                    dataRowMinHeight: 34,
                    dataRowMaxHeight: 42,
                    columns: const [
                      DataColumn(label: Text('Start')),
                      DataColumn(label: Text('Point')),
                      DataColumn(label: Text('Loss')),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: trajectories.map((t) {
                      final pt = t.points.isNotEmpty
                          ? t.points[math.min(iter, t.points.length - 1)]
                          : null;
                      final done = iter >= t.points.length - 1;
                      return DataRow(
                        cells: [
                          DataCell(
                            Text('(${ma5Fmt(t.start.x, 2)}, ${ma5Fmt(t.start.y, 2)})'),
                          ),
                          DataCell(
                            Text('(${ma5Fmt(pt?.x, 3)}, ${ma5Fmt(pt?.y, 3)})'),
                          ),
                          DataCell(Text(ma5Fmt(pt?.loss, 4))),
                          DataCell(
                            Text(
                              done
                                  ? optimizerStatusLabel(t.status)
                                  : 'Iter $iter',
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _numField(
    TextEditingController ctrl,
    String label,
    ValueChanged<String> onChanged,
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
      onChanged: onChanged,
    );
  }
}

class _Ma5Card extends StatelessWidget {
  final Widget child;
  const _Ma5Card({required this.child});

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

class _Ma5Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Ma5Legend({required this.color, required this.label});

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

class _SurfaceCell {
  final double fx0;
  final double fy0;
  final double fx1;
  final double fy1;
  final Color color;

  const _SurfaceCell(this.fx0, this.fy0, this.fx1, this.fy1, this.color);
}

class _ContourSeg {
  final double ax;
  final double ay;
  final double bx;
  final double by;

  const _ContourSeg(this.ax, this.ay, this.bx, this.by);
}

class _SurfaceGrid {
  final List<_SurfaceCell> cells;
  final List<_ContourSeg> segments;

  const _SurfaceGrid(this.cells, this.segments);

  static Color _colorFor(double t) {
    const stops = [
      (0.0, [236, 242, 250]),
      (0.32, [154, 194, 218]),
      (0.62, [240, 212, 139]),
      (1.0, [191, 94, 80]),
    ];
    final q = t.clamp(0.0, 1.0);
    var i = 0;
    while (i < stops.length - 2 && q > stops[i + 1].$1) {
      i++;
    }
    final a = stops[i];
    final b = stops[i + 1];
    final u = (q - a.$1) / (b.$1 - a.$1);
    final r = (a.$2[0] + (b.$2[0] - a.$2[0]) * u).round();
    final g = (a.$2[1] + (b.$2[1] - a.$2[1]) * u).round();
    final bl = (a.$2[2] + (b.$2[2] - a.$2[2]) * u).round();
    return Color.fromARGB(230, r, g, bl);
  }

  factory _SurfaceGrid.build(Landscape l, {int nx = 44, int ny = 38}) {
    final xs = List.generate(
      nx + 1,
      (i) => l.xMin + (l.xMax - l.xMin) * i / nx,
    );
    final ys = List.generate(
      ny + 1,
      (j) => l.yMin + (l.yMax - l.yMin) * j / ny,
    );
    final values = List.generate(
      ny + 1,
      (j) => List.generate(nx + 1, (i) {
        final v = l.f(Point2(xs[i], ys[j]));
        return v.isFinite ? v.clamp(-1e5, 1e5).toDouble() : 1e5;
      }),
    );

    var low = double.infinity;
    var high = -double.infinity;
    for (final row in values) {
      for (final v in row) {
        if (v < low) low = v;
        if (v > high) high = v;
      }
    }
    if (l.id == LandscapeId.rosenbrock) {
      low = 0;
      high = 200;
    }
    final denom = math.max(1e-10, high - low);

    final cells = <_SurfaceCell>[];
    for (var j = 0; j < ny; j++) {
      for (var i = 0; i < nx; i++) {
        final avg = (values[j][i].clamp(low, high) +
                values[j][i + 1].clamp(low, high) +
                values[j + 1][i + 1].clamp(low, high) +
                values[j + 1][i].clamp(low, high)) /
            4.0;
        cells.add(
          _SurfaceCell(
            i / nx,
            j / ny,
            (i + 1) / nx,
            (j + 1) / ny,
            _colorFor((avg - low) / denom),
          ),
        );
      }
    }

    final segments = <_ContourSeg>[];
    for (final level in l.contourLevels) {
      for (var j = 0; j < ny; j++) {
        for (var i = 0; i < nx; i++) {
          final ps = [
            (i / nx, j / ny),
            ((i + 1) / nx, j / ny),
            ((i + 1) / nx, (j + 1) / ny),
            (i / nx, (j + 1) / ny),
          ];
          final vs = [
            values[j][i],
            values[j][i + 1],
            values[j + 1][i + 1],
            values[j + 1][i],
          ];
          final hits = <(double, double)>[];
          for (var edge = 0; edge < 4; edge++) {
            final next = (edge + 1) % 4;
            final va = vs[edge];
            final vb = vs[next];
            if ((va < level && vb >= level) || (va >= level && vb < level)) {
              final den = vb - va;
              final t = den.abs() < 1e-14 ? 0.5 : (level - va) / den;
              hits.add((
                ps[edge].$1 + t * (ps[next].$1 - ps[edge].$1),
                ps[edge].$2 + t * (ps[next].$2 - ps[edge].$2),
              ));
            }
          }
          for (var k = 0; k + 1 < hits.length; k += 2) {
            segments.add(
              _ContourSeg(
                hits[k].$1,
                hits[k].$2,
                hits[k + 1].$1,
                hits[k + 1].$2,
              ),
            );
          }
        }
      }
    }

    return _SurfaceGrid(cells, segments);
  }
}

class _ContourPainter extends CustomPainter {
  final Landscape landscape;
  final _SurfaceGrid surface;
  final List<Trajectory> trajectories;
  final int activeIteration;
  final Point2 start;

  _ContourPainter({
    required this.landscape,
    required this.surface,
    required this.trajectories,
    required this.activeIteration,
    required this.start,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 40.0, mr = 14.0, mt = 24.0, mb = 28.0;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);

    double sx(double x) =>
        ml + ((x - landscape.xMin) / (landscape.xMax - landscape.xMin)) * pw;
    double sy(double y) =>
        mt + ((landscape.yMax - y) / (landscape.yMax - landscape.yMin)) * ph;

    // Heatmap cells
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(ml, mt, pw, ph));
    for (final c in surface.cells) {
      final left = ml + c.fx0 * pw;
      final right = ml + c.fx1 * pw;
      final bottom = mt + (1 - c.fy0) * ph;
      final top = mt + (1 - c.fy1) * ph;
      canvas.drawRect(
        Rect.fromLTRB(left, top, right + 0.5, bottom + 0.5),
        Paint()..color = c.color,
      );
    }

    // Contour lines
    final contourPaint = Paint()
      ..color = const Color(0x551E293B)
      ..strokeWidth = 0.9;
    for (final s in surface.segments) {
      canvas.drawLine(
        Offset(ml + s.ax * pw, mt + (1 - s.ay) * ph),
        Offset(ml + s.bx * pw, mt + (1 - s.by) * ph),
        contourPaint,
      );
    }

    // Global minimum
    final gm = landscape.globalMinimum;
    if (gm != null) {
      final gp = Offset(sx(gm.x), sy(gm.y));
      canvas.drawCircle(gp, 7, Paint()..color = const Color(0xFF16A34A));
      canvas.drawCircle(
        gp,
        7,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // Trajectories
    for (var idx = 0; idx < trajectories.length; idx++) {
      final t = trajectories[idx];
      final color = _pathColors[idx % _pathColors.length];
      final count = math.min(activeIteration + 1, t.points.length);
      if (count >= 2) {
        final path = Path()
          ..moveTo(sx(t.points.first.x), sy(t.points.first.y));
        for (var i = 1; i < count; i++) {
          path.lineTo(sx(t.points[i].x), sy(t.points[i].y));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = idx == 0 ? 2.6 : 1.9
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }

      // Start point
      canvas.drawCircle(
        Offset(sx(t.start.x), sy(t.start.y)),
        idx == 0 ? 5.0 : 4.0,
        Paint()..color = const Color(0xFF0F172A),
      );

      // Active point
      if (count > 0) {
        final curPt = t.points[count - 1];
        final curPx = Offset(sx(curPt.x), sy(curPt.y));
        canvas.drawCircle(curPx, idx == 0 ? 6.0 : 4.8, Paint()..color = color);
        canvas.drawCircle(
          curPx,
          idx == 0 ? 6.0 : 4.8,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    canvas.restore();

    // Axis ticks
    for (var i = 0; i <= 4; i++) {
      final tx = landscape.xMin + (landscape.xMax - landscape.xMin) * i / 4;
      final ty = landscape.yMin + (landscape.yMax - landscape.yMin) * i / 4;
      paintLabel(
        canvas,
        ma5Fmt(tx, 1),
        Offset(sx(tx) - 8, size.height - mb + 4),
        color: Colors.white60,
        size: 10,
      );
      paintLabel(
        canvas,
        ma5Fmt(ty, 1),
        Offset(4, sy(ty) - 6),
        color: Colors.white60,
        size: 10,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ContourPainter oldDelegate) =>
      landscape.id != oldDelegate.landscape.id ||
      activeIteration != oldDelegate.activeIteration ||
      start.x != oldDelegate.start.x ||
      start.y != oldDelegate.start.y ||
      trajectories.length != oldDelegate.trajectories.length;
}

class _Ma5LossPainter extends CustomPainter {
  final List<Trajectory> trajectories;
  final int activeIteration;

  _Ma5LossPainter({
    required this.trajectories,
    required this.activeIteration,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 48.0, mr = 14.0, mt = 24.0, mb = 24.0;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);

    final values = trajectories
        .expand((t) => t.points.map((p) => p.loss))
        .where((v) => v.isFinite)
        .toList();
    var minV = values.isEmpty ? 0.0 : math.min(0.0, values.reduce(math.min));
    var maxV = values.isEmpty ? 1.0 : math.max(1.0, values.reduce(math.max));
    if (maxV - minV < 1e-8) {
      maxV += 0.5;
      minV -= 0.5;
    }

    final maxN = trajectories.isEmpty
        ? 10
        : math.max(
            10,
            trajectories
                .map((t) => math.max(0, t.points.length - 1))
                .reduce(math.max),
          );

    double sx(num n) => ml + (n / maxN) * pw;
    double sy(double v) =>
        mt + ((maxV - v.clamp(minV, maxV)) / (maxV - minV)) * ph;

    final gridP = Paint()
      ..color = const Color(0x2294A3B8)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 4; i++) {
      final v = minV + (maxV - minV) * i / 4;
      final py = sy(v);
      canvas.drawLine(Offset(ml, py), Offset(size.width - mr, py), gridP);
      paintLabel(
        canvas,
        v.abs() >= 1000 ? v.toStringAsExponential(1) : ma5Fmt(v, 2),
        Offset(4, py - 6),
        color: Colors.white54,
        size: 9.5,
      );
    }

    canvas.drawLine(
      Offset(ml, size.height - mb),
      Offset(size.width - mr, size.height - mb),
      Paint()
        ..color = const Color(0x8894A3B8)
        ..strokeWidth = 1.0,
    );

    // Iteration cursor
    final cx = sx(math.min(activeIteration, maxN));
    canvas.drawLine(
      Offset(cx, mt),
      Offset(cx, size.height - mb),
      Paint()
        ..color = Colors.white30
        ..strokeWidth = 1.2,
    );

    for (var idx = 0; idx < trajectories.length; idx++) {
      final t = trajectories[idx];
      final count = math.min(activeIteration + 1, t.points.length);
      if (count == 0) continue;
      final color = _pathColors[idx % _pathColors.length];
      if (count >= 2) {
        final path = Path()
          ..moveTo(sx(0), sy(t.points.first.loss));
        for (var i = 1; i < count; i++) {
          path.lineTo(sx(i), sy(t.points[i].loss));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = idx == 0 ? 2.4 : 1.7,
        );
      }
      final last = t.points[count - 1];
      canvas.drawCircle(
        Offset(sx(count - 1), sy(last.loss)),
        4.0,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Ma5LossPainter oldDelegate) =>
      activeIteration != oldDelegate.activeIteration ||
      trajectories.length != oldDelegate.trajectories.length;
}
