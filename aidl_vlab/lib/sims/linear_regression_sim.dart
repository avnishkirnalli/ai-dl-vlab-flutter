import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'sim_kit.dart';

class LinearRegressionSim extends StatefulWidget {
  const LinearRegressionSim({super.key});
  @override
  State<LinearRegressionSim> createState() => _LinearRegressionSimState();
}

class _LinearRegressionSimState extends State<LinearRegressionSim> with TickerProviderStateMixin, SimLoop {
  final _rng = math.Random(4);
  List<Offset> pts = [];
  double w = -0.6, b = 0.85;
  double lr = 0.3;
  final List<double> loss = [];
  final List<Offset> path = [];
  double _acc = 0;
  int epoch = 0;
  int? _drag;

  @override
  void initState() {
    super.initState();
    _seed();
  }

  void _seed() {
    pts = List.generate(9, (i) {
      final x = 0.08 + i * 0.1 + _rng.nextDouble() * 0.04;
      return Offset(x, (0.62 * x + 0.18 + (_rng.nextDouble() - 0.5) * 0.16).clamp(0.02, 0.98));
    });
    _resetModel();
  }

  void _resetModel() {
    w = -0.6;
    b = 0.85;
    epoch = 0;
    loss
      ..clear()
      ..add(_cost(w, b));
    path
      ..clear()
      ..add(Offset(w, b));
  }

  double _cost(double w, double b) {
    if (pts.isEmpty) return 0;
    var s = 0.0;
    for (final p in pts) {
      final e = w * p.dx + b - p.dy;
      s += e * e;
    }
    return s / pts.length;
  }

  void _step() {
    if (pts.isEmpty) return;
    var gw = 0.0, gb = 0.0;
    for (final p in pts) {
      final e = w * p.dx + b - p.dy;
      gw += 2 * e * p.dx;
      gb += 2 * e;
    }
    w -= lr * gw / pts.length;
    b -= lr * gb / pts.length;
    w = w.clamp(-6.0, 6.0);
    b = b.clamp(-6.0, 6.0);
    epoch++;
    loss.add(_cost(w, b));
    if (loss.length > 160) loss.removeAt(0);
    path.add(Offset(w, b));
    if (path.length > 300) path.removeAt(0);
  }

  @override
  void tick(double dt) {
    _acc += dt;
    while (_acc > 1 / 24) {
      _acc -= 1 / 24;
      _step();
    }
    setState(() {});
  }

  void _onTapDown(Offset local, Size size) {
    final vp = PlotSpace(size);
    for (var i = 0; i < pts.length; i++) {
      if ((vp.toPx(pts[i]) - local).distance < 22) {
        _drag = i;
        return;
      }
    }
    setState(() {
      pts.add(vp.toData(local));
      loss.add(_cost(w, b));
    });
  }

  @override
  Widget build(BuildContext context) {
    final r2 = _r2();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.1,
          caption: 'Tap to add · drag to move',
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              return SimTouch(
                onDown: (p) => _onTapDown(p, size),
                onMove: (p) {
                  if (_drag != null) setState(() => pts[_drag!] = PlotSpace(size).toData(p));
                },
                onUp: () => _drag = null,
                child: CustomPaint(size: size, painter: _LRPainter(pts, w, b)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SimControls(
          running: running,
          onPlay: toggleRun,
          onStep: () => setState(_step),
          onReset: () => setState(() {
            running = false;
            _resetModel();
          }),
          extra: [
            SimButton(icon: Icons.shuffle_rounded, label: 'New data', onTap: () => setState(_seed)),
            SimButton(
              icon: Icons.delete_sweep_rounded,
              label: 'Clear',
              onTap: () => setState(() {
                pts.clear();
                _resetModel();
              }),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Learning rate',
          value: lr,
          min: 0.02,
          max: 1.4,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) => setState(() => lr = v),
        ),
        const SizedBox(height: 4),
        MetricRow([
          Metric('ŷ = w·x + b', '${w.toStringAsFixed(2)}x ${b >= 0 ? '+' : '−'} ${b.abs().toStringAsFixed(2)}'),
          Metric('Epoch', '$epoch', color: AppColors.ink),
          Metric('R²', r2.isNaN ? '—' : r2.toStringAsFixed(3), color: AppColors.right),
        ]),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 5,
              child: Sparkline(values: loss, label: 'MSE loss', height: 120),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 120,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      Positioned.fill(child: CustomPaint(painter: _SurfacePainter(pts, path, w, b))),
                      const Positioned(
                        left: 8,
                        top: 6,
                        child: Text(
                          'Cost surface J(w,b)',
                          style: TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  double _r2() {
    if (pts.length < 2) return double.nan;
    final mean = pts.fold<double>(0, (s, p) => s + p.dy) / pts.length;
    var ssTot = 0.0, ssRes = 0.0;
    for (final p in pts) {
      ssTot += math.pow(p.dy - mean, 2);
      ssRes += math.pow(w * p.dx + b - p.dy, 2);
    }
    return ssTot == 0 ? double.nan : 1 - ssRes / ssTot;
  }
}

class _LRPainter extends CustomPainter {
  final List<Offset> pts;
  final double w, b;
  _LRPainter(this.pts, this.w, this.b);

  @override
  void paint(Canvas canvas, Size size) {
    paintGrid(canvas, size);
    final vp = PlotSpace(size);
    final a = vp.toPx(Offset(0, b));
    final c = vp.toPx(Offset(1, w + b));

    // Residuals
    for (final p in pts) {
      final px = vp.toPx(p);
      final on = vp.toPx(Offset(p.dx, w * p.dx + b));
      final over = p.dy > w * p.dx + b;
      canvas.drawLine(
        px,
        on,
        Paint()
          ..color = (over ? AppColors.classes[1] : AppColors.classes[0]).withValues(alpha: 0.7)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      // squared-error square, drawn faintly
      final side = (on.dy - px.dy).abs();
      canvas.drawRect(
        Rect.fromLTWH(px.dx, math.min(px.dy, on.dy), side, side),
        Paint()..color = (over ? AppColors.classes[1] : AppColors.classes[0]).withValues(alpha: 0.07),
      );
    }

    // Line glow + line
    canvas.drawLine(
      a,
      c,
      Paint()
        ..color = const Color(0xFFFFC145).withValues(alpha: 0.25)
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      a,
      c,
      Paint()
        ..color = const Color(0xFFFFC145)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    for (final p in pts) {
      paintGlowDot(canvas, vp.toPx(p), const Color(0xFF8B7CFF), r: 6.5);
    }
    paintLabel(canvas, 'x →', Offset(size.width - 30, size.height - 18), color: Colors.white38);
    paintLabel(canvas, 'y ↑', const Offset(8, 32), color: Colors.white38);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _SurfacePainter extends CustomPainter {
  final List<Offset> pts, path;
  final double w, b;
  _SurfacePainter(this.pts, this.path, this.w, this.b);
  static const wMin = -2.0, wMax = 2.5, bMin = -1.2, bMax = 1.8;

  double _cost(double w, double b) {
    if (pts.isEmpty) return 0;
    var s = 0.0;
    for (final p in pts) {
      final e = w * p.dx + b - p.dy;
      s += e * e;
    }
    return s / pts.length;
  }

  Offset _px(Offset wb, Size s) => Offset((wb.dx - wMin) / (wMax - wMin) * s.width, (1 - (wb.dy - bMin) / (bMax - bMin)) * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    paintField(canvas, size, 26, (x, y) {
      final c = _cost(wMin + x * (wMax - wMin), bMin + y * (bMax - bMin));
      final t = 1 - (math.log(c + 1e-3) - math.log(1e-3)) / (math.log(4) - math.log(1e-3));
      // contour banding
      final band = ((t * 10) % 1) < 0.08 ? 0.12 : 0.0;
      return magma(t * 0.95 + band);
    });
    if (path.length > 1) {
      final p = Path()..moveTo(_px(path.first, size).dx, _px(path.first, size).dy);
      for (final q in path.skip(1)) {
        final o = _px(q, size);
        p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    paintGlowDot(canvas, _px(Offset(w, b), size), Colors.white, r: 4);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
