import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'sim_kit.dart';

class InceptionSim extends StatefulWidget {
  const InceptionSim({super.key});
  @override
  State<InceptionSim> createState() => _InceptionSimState();
}

class _InceptionSimState extends State<InceptionSim> with TickerProviderStateMixin, SimLoop {
  bool residual = true;
  double t = 0;
  int depth = 30;
  double back = 0;

  @override
  bool get alwaysAnimate => true;

  @override
  void initState() {
    super.initState();
    running = true;
  }

  @override
  void tick(double dt) {
    setState(() {
      if (running) t = (t + dt * 0.35) % 1;
      back = (back + dt * 0.5) % 1;
    });
  }

  List<double> _grads() {
    final r = math.Random(depth * 7 + (residual ? 1 : 0));
    final g = <double>[];
    var v = 1.0;
    for (var l = 0; l < depth; l++) {
      g.add(v);
      final local = residual ? 1 + (r.nextDouble() - 0.5) * 0.12 : 0.62 + r.nextDouble() * 0.3;
      v *= local;
    }
    return g.reversed.toList(); // index 0 = first (input-side) layer
  }

  @override
  Widget build(BuildContext context) {
    final g = _grads();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 0.95,
          caption: residual ? 'Inception-ResNet block' : 'Inception block (no skip)',
          child: CustomPaint(painter: _BlockPainter(t, residual)),
        ),
        const SizedBox(height: 12),
        SimControls(
          running: running,
          playLabel: 'Animate',
          onPlay: toggleRun,
          onReset: () => setState(() => t = 0),
          extra: [
            FilterChip(
              selected: residual,
              onSelected: (v) => setState(() => residual = v),
              label: const Text('Residual skip'),
              avatar: Icon(residual ? Icons.alt_route_rounded : Icons.block_rounded, size: 18),
              selectedColor: AppColors.blush,
              checkmarkColor: AppColors.maroon,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Gradient reaching each layer during backprop', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 8),
        SimPanel(aspectRatio: 2.2, child: CustomPaint(painter: _GradPainter(g, back, residual))),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Depth',
          value: depth.toDouble(),
          min: 5,
          max: 60,
          divisions: 55,
          format: (v) => '${v.round()}',
          onChanged: (v) => setState(() => depth = v.round()),
        ),
        MetricRow([
          Metric(
            'Gradient at layer 1',
            g.first < 1e-3 ? g.first.toStringAsExponential(1) : g.first.toStringAsFixed(3),
            color: g.first < 0.01 ? AppColors.wrong : AppColors.right,
          ),
          Metric('Status', g.first < 0.01 ? 'Vanishing' : 'Healthy', color: g.first < 0.01 ? AppColors.wrong : AppColors.right),
        ]),
        const SizedBox(height: 10),
        HintBanner(
          residual
              ? 'With y = F(x) + x, each block passes gradient through its "+x" path, so even layer 1 still learns.'
              : 'Without skips, gradient is multiplied by a factor < 1 at every layer and fades away for deep networks.',
        ),
      ],
    );
  }
}

class _BlockPainter extends CustomPainter {
  final double t;
  final bool residual;
  _BlockPainter(this.t, this.residual);

  static const branchColors = [Color(0xFF3DD6D0), Color(0xFF8B7CFF), Color(0xFFFF5D73), Color(0xFFFFC145)];

  void _box(Canvas canvas, Rect r, String label, Color c, {bool lit = false}) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(9));
    if (lit) canvas.drawRRect(rr.inflate(5), Paint()..color = c.withValues(alpha: 0.25));
    canvas.drawRRect(rr, Paint()..color = Color.lerp(const Color(0xFF1A2140), c, lit ? 0.55 : 0.28)!);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    paintLabel(canvas, label, r.center, center: true, color: Colors.white, size: 10.5, weight: FontWeight.w800);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cx = w * 0.46;
    final input = Rect.fromCenter(center: Offset(cx, h * 0.1), width: w * 0.36, height: h * 0.07);
    final concat = Rect.fromCenter(center: Offset(cx, h * 0.68), width: w * 0.62, height: h * 0.07);
    final lin = Rect.fromCenter(center: Offset(cx, h * 0.79), width: w * 0.36, height: h * 0.065);
    final addC = Offset(cx, h * 0.88);
    final out = Rect.fromCenter(center: Offset(cx, h * 0.96), width: w * 0.3, height: h * 0.06);

    final bx = [0.14, 0.36, 0.58, 0.8].map((f) => w * f * 0.94 + w * 0.0).toList();
    final branches = [
      ['1×1'],
      ['1×1', '3×3'],
      ['1×1', '3×3', '3×3'],
      ['Pool', '1×1'],
    ];
    final bw = w * 0.18, bh = h * 0.065;

    final line = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    // Data flow progress: 0–0.15 input, 0.15–0.6 branches, 0.6–0.75 concat, 0.75–0.9 add, 0.9–1 out
    for (var b = 0; b < 4; b++) {
      final steps = branches[b];
      final ys = [for (var s = 0; s < steps.length; s++) h * (0.25 + s * 0.13)];
      final top = Offset(bx[b], ys.first - bh / 2);
      canvas.drawPath(
        Path()
          ..moveTo(input.center.dx, input.bottom)
          ..cubicTo(input.center.dx, input.bottom + 20, top.dx, top.dy - 20, top.dx, top.dy),
        line,
      );
      canvas.drawLine(Offset(bx[b], ys.last + bh / 2), Offset(bx[b], concat.top), line);
      for (var s = 1; s < steps.length; s++) {
        canvas.drawLine(Offset(bx[b], ys[s - 1] + bh / 2), Offset(bx[b], ys[s] - bh / 2), line);
      }
      // particle along branch
      final bt = ((t - 0.15) / 0.45);
      if (bt >= 0 && bt <= 1) {
        final y0 = input.bottom, y1 = concat.top;
        final p = Offset(input.center.dx + (bx[b] - input.center.dx) * math.min(1, bt * 3), y0 + (y1 - y0) * bt);
        canvas.drawCircle(p, 9, Paint()..color = branchColors[b].withValues(alpha: 0.25));
        canvas.drawCircle(p, 4.5, Paint()..color = branchColors[b]);
      }
      for (var s = 0; s < steps.length; s++) {
        final lit = t > 0.15 + 0.45 * (ys[s] - input.bottom) / (concat.top - input.bottom) - 0.04 && t < 0.62;
        _box(
          canvas,
          Rect.fromCenter(center: Offset(bx[b], ys[s]), width: bw, height: bh),
          steps[s],
          branchColors[b],
          lit: lit,
        );
      }
    }

    canvas.drawLine(Offset(cx, concat.bottom), Offset(cx, lin.top), line);
    canvas.drawLine(Offset(cx, lin.bottom), Offset(cx, addC.dy - 10), line);
    canvas.drawLine(Offset(cx, addC.dy + 10), Offset(cx, out.top), line);

    // Residual skip path around the right side
    if (residual) {
      final skip = Path()
        ..moveTo(input.right, input.center.dy)
        ..lineTo(w * 0.95, input.center.dy)
        ..lineTo(w * 0.95, addC.dy)
        ..lineTo(cx + 10, addC.dy);
      canvas.drawPath(
        skip,
        Paint()
          ..color = const Color(0xFF6BD968).withValues(alpha: 0.3)
          ..strokeWidth = 8
          ..style = PaintingStyle.stroke,
      );
      canvas.drawPath(
        skip,
        Paint()
          ..color = const Color(0xFF6BD968)
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke,
      );
      paintLabel(
        canvas,
        '+ x (identity)',
        Offset(w * 0.95 - 4, h * 0.5),
        color: const Color(0xFF6BD968),
        size: 10,
        weight: FontWeight.w800,
        bg: AppColors.simBg,
      );
      // particle on skip
      final metric = skip.computeMetrics().first;
      final st = (t / 0.88).clamp(0.0, 1.0);
      final pos = metric.getTangentForOffset(metric.length * st)?.position;
      if (pos != null && t < 0.88) {
        canvas.drawCircle(pos, 10, Paint()..color = const Color(0xFF6BD968).withValues(alpha: 0.3));
        canvas.drawCircle(pos, 5, Paint()..color = const Color(0xFF6BD968));
      }
    }

    _box(canvas, input, 'Input x', Colors.white, lit: t < 0.15);
    _box(canvas, concat, 'Concatenate (channels)', const Color(0xFF64B5F6), lit: t >= 0.6 && t < 0.75);
    _box(canvas, lin, '1×1 linear  F(x)', const Color(0xFF64B5F6), lit: t >= 0.72 && t < 0.86);
    // add node
    final addLit = t >= 0.84 && t < 0.94;
    canvas.drawCircle(addC, addLit ? 14 : 11, Paint()..color = residual ? const Color(0xFF6BD968) : Colors.white24);
    paintLabel(canvas, residual ? '+' : '·', addC, center: true, color: AppColors.simBg, size: 16, weight: FontWeight.w900);
    _box(canvas, out, residual ? 'ReLU(F(x)+x)' : 'ReLU(F(x))', const Color(0xFFFF8A3D), lit: t >= 0.92);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _GradPainter extends CustomPainter {
  final List<double> g;
  final double back;
  final bool residual;
  _GradPainter(this.g, this.back, this.residual);
  @override
  void paint(Canvas canvas, Size size) {
    final n = g.length;
    final padL = 12.0, padB = 22.0, padT = 18.0;
    final w = (size.width - padL * 2) / n;
    final hh = size.height - padB - padT;
    // log-scale: 1 → full, 1e-6 → 0
    double hgt(double v) => ((math.log(v.clamp(1e-6, 10)) / math.ln10 + 6) / 6.3).clamp(0.0, 1.0) * hh;
    for (var i = 0; i < n; i++) {
      final v = g[i];
      final bh = hgt(v);
      final c = v < 0.01
          ? AppColors.classes[0]
          : v < 0.2
          ? AppColors.classes[2]
          : AppColors.classes[4];
      final r = Rect.fromLTWH(padL + i * w + w * 0.15, padT + hh - bh, w * 0.7, bh);
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(math.min(3, w * 0.3))), Paint()..color = c);
    }
    // backward pulse travelling from output (right) to input (left)
    final px = size.width - padL - back * (size.width - padL * 2);
    canvas.drawRect(
      Rect.fromLTWH(px - 10, padT, 20, hh),
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(px - 10, 0, 20, 1)),
    );
    paintLabel(canvas, '← layer 1 (input)', Offset(padL, size.height - 16), color: Colors.white54, size: 10);
    paintLabel(canvas, 'output →', Offset(size.width - padL - 48, size.height - 16), color: Colors.white54, size: 10);
    paintLabel(canvas, 'log |∂L/∂x|', const Offset(12, 4), color: Colors.white54, size: 10);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
