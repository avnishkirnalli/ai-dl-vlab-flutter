import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'sim_kit.dart';

class LabeledPoint {
  Offset p;
  int label;
  LabeledPoint(this.p, this.label);
}

List<LabeledPoint> blobs(math.Random r, List<Offset> centers, int each, double spread) => [
  for (var c = 0; c < centers.length; c++)
    for (var i = 0; i < each; i++)
      LabeledPoint(
        Offset((centers[c].dx + _gauss(r) * spread).clamp(0.03, 0.97), (centers[c].dy + _gauss(r) * spread).clamp(0.03, 0.97)),
        c,
      ),
];

double _gauss(math.Random r) => math.sqrt(-2 * math.log(r.nextDouble() + 1e-12)) * math.cos(2 * math.pi * r.nextDouble());

class LogisticRegressionSim extends StatefulWidget {
  const LogisticRegressionSim({super.key});
  @override
  State<LogisticRegressionSim> createState() => _LogisticRegressionSimState();
}

class _LogisticRegressionSimState extends State<LogisticRegressionSim> with TickerProviderStateMixin, SimLoop {
  final _rng = math.Random(7);
  late List<LabeledPoint> pts;
  double w1 = 0.5, w2 = -0.5, b = 0;
  double lr = 2.0;
  int brush = 0;
  int epoch = 0;
  final loss = <double>[];
  double _acc = 0;
  int? _drag;

  @override
  void initState() {
    super.initState();
    _seed();
  }

  void _seed() {
    pts = blobs(_rng, const [Offset(0.3, 0.68), Offset(0.68, 0.32)], 14, 0.11);
    _resetModel();
  }

  void _resetModel() {
    w1 = 0.5;
    w2 = -0.5;
    b = 0;
    epoch = 0;
    loss
      ..clear()
      ..add(_loss());
  }

  double _p(Offset x) => sigmoid(w1 * (x.dx - 0.5) * 6 + w2 * (x.dy - 0.5) * 6 + b);

  double _loss() {
    if (pts.isEmpty) return 0;
    var s = 0.0;
    for (final q in pts) {
      final p = _p(q.p).clamp(1e-6, 1 - 1e-6);
      s += -(q.label * math.log(p) + (1 - q.label) * math.log(1 - p));
    }
    return s / pts.length;
  }

  double get accuracy {
    if (pts.isEmpty) return 0;
    return pts.where((q) => (_p(q.p) >= 0.5 ? 1 : 0) == q.label).length / pts.length;
  }

  void _step() {
    if (pts.isEmpty) return;
    var g1 = 0.0, g2 = 0.0, gb = 0.0;
    for (final q in pts) {
      final e = _p(q.p) - q.label;
      g1 += e * (q.p.dx - 0.5) * 6;
      g2 += e * (q.p.dy - 0.5) * 6;
      gb += e;
    }
    final n = pts.length;
    w1 -= lr * g1 / n * 0.2;
    w2 -= lr * g2 / n * 0.2;
    b -= lr * gb / n * 0.2;
    epoch++;
    loss.add(_loss());
    if (loss.length > 160) loss.removeAt(0);
  }

  @override
  void tick(double dt) {
    _acc += dt;
    while (_acc > 1 / 30) {
      _acc -= 1 / 30;
      _step();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.1,
          caption: 'Shading = P(teal)',
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              final vp = PlotSpace(size);
              return SimTouch(
                onDown: (local) {
                  for (var i = 0; i < pts.length; i++) {
                    if ((vp.toPx(pts[i].p) - local).distance < 20) {
                      _drag = i;
                      return;
                    }
                  }
                  setState(() => pts.add(LabeledPoint(vp.toData(local), brush)));
                },
                onMove: (local) {
                  if (_drag != null) setState(() => pts[_drag!].p = vp.toData(local));
                },
                onUp: () => _drag = null,
                child: CustomPaint(size: size, painter: _LogPainter(pts, _p, w1, w2, b)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Add class:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            SegmentPicker<int>(
              items: [(0, 'Rose (0)', AppColors.classes[0]), (1, 'Teal (1)', AppColors.classes[1])],
              value: brush,
              onChanged: (v) => setState(() => brush = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SimControls(
          running: running,
          onPlay: toggleRun,
          onStep: () => setState(_step),
          onReset: () => setState(() {
            running = false;
            _resetModel();
          }),
          extra: [SimButton(icon: Icons.shuffle_rounded, label: 'New data', onTap: () => setState(_seed))],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Learning rate',
          value: lr,
          min: 0.1,
          max: 6,
          format: (v) => v.toStringAsFixed(1),
          onChanged: (v) => setState(() => lr = v),
        ),
        MetricRow([
          Metric('Accuracy', '${(accuracy * 100).round()}%', color: AppColors.right),
          Metric('BCE loss', _loss().toStringAsFixed(3)),
          Metric('Epoch', '$epoch', color: AppColors.ink),
        ]),
        const SizedBox(height: 10),
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'σ(z) — each dot is a training point',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
              Expanded(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _SigmoidPainter(pts, (x) => w1 * (x.dx - 0.5) * 6 + w2 * (x.dy - 0.5) * 6 + b),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Sparkline(values: loss, label: 'Cross-entropy loss'),
      ],
    );
  }
}

class _LogPainter extends CustomPainter {
  final List<LabeledPoint> pts;
  final double Function(Offset) prob;
  final double w1, w2, b;
  _LogPainter(this.pts, this.prob, this.w1, this.w2, this.b);

  @override
  void paint(Canvas canvas, Size size) {
    paintField(canvas, size, 36, (x, y) => classBlend(AppColors.classes[0], AppColors.classes[1], prob(Offset(x, y))));
    paintGrid(canvas, size);
    // Decision boundary: w1*(x-.5)*6 + w2*(y-.5)*6 + b = 0
    final vp = PlotSpace(size);
    final pts2 = <Offset>[];
    if (w2.abs() > 1e-6) {
      for (final x in [-0.5, 1.5]) {
        final y = 0.5 - (w1 * (x - 0.5) * 6 + b) / (w2 * 6);
        pts2.add(vp.toPx(Offset(x, y)));
      }
    } else if (w1.abs() > 1e-6) {
      final x = 0.5 - b / (w1 * 6);
      pts2.addAll([vp.toPx(Offset(x, -0.5)), vp.toPx(Offset(x, 1.5))]);
    }
    if (pts2.length == 2) {
      canvas.drawLine(
        pts2[0],
        pts2[1],
        Paint()
          ..color = Colors.white.withValues(alpha: 0.25)
          ..strokeWidth = 10,
      );
      canvas.drawLine(
        pts2[0],
        pts2[1],
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.4,
      );
    }
    for (final q in pts) {
      final ok = (prob(q.p) >= 0.5 ? 1 : 0) == q.label;
      paintGlowDot(canvas, vp.toPx(q.p), AppColors.classes[q.label], r: 6.5);
      if (!ok) {
        final c = vp.toPx(q.p);
        final p = Paint()
          ..color = Colors.white
          ..strokeWidth = 2;
        canvas.drawLine(c + const Offset(-4, -4), c + const Offset(4, 4), p);
        canvas.drawLine(c + const Offset(4, -4), c + const Offset(-4, 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _SigmoidPainter extends CustomPainter {
  final List<LabeledPoint> pts;
  final double Function(Offset) z;
  _SigmoidPainter(this.pts, this.z);
  @override
  void paint(Canvas canvas, Size size) {
    const zr = 8.0;
    Offset px(double zz, double s) => Offset((zz + zr) / (2 * zr) * size.width, (1 - s) * size.height);
    final axis = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    canvas.drawLine(px(-zr, 0.5), px(zr, 0.5), axis);
    canvas.drawLine(px(0, 0), px(0, 1), axis);
    final path = Path();
    for (var i = 0; i <= 80; i++) {
      final zz = -zr + i / 80 * 2 * zr;
      final o = px(zz, sigmoid(zz));
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    for (final q in pts) {
      final zz = z(q.p).clamp(-zr, zr);
      final o = px(zz, sigmoid(zz));
      canvas.drawCircle(o, 4.5, Paint()..color = AppColors.classes[q.label]);
      canvas.drawCircle(
        o,
        4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    paintLabel(canvas, '0.5', px(-zr, 0.5) + const Offset(0, -14), color: AppColors.muted, size: 10);
    paintLabel(canvas, 'z = 0', px(0, 0) + const Offset(4, -14), color: AppColors.muted, size: 10);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
