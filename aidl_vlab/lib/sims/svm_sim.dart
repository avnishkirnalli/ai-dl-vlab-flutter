import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'logistic_regression_sim.dart' show LabeledPoint, blobs;
import 'sim_kit.dart';

class SvmSim extends StatefulWidget {
  const SvmSim({super.key});
  @override
  State<SvmSim> createState() => _SvmSimState();
}

class _SvmSimState extends State<SvmSim> with TickerProviderStateMixin, SimLoop {
  final _rng = math.Random(21);
  late List<LabeledPoint> pts;
  double w1 = 0.2, w2 = 0.1, b = 0;
  double logC = 0.5; // C = 10^logC
  int iters = 0;
  int? _drag;
  int brush = 0;

  double get c => math.pow(10, logC).toDouble();

  @override
  void initState() {
    super.initState();
    _seed();
    running = true;
  }

  void _seed() {
    pts = blobs(_rng, const [Offset(0.3, 0.32), Offset(0.7, 0.7)], 12, 0.1);
    _resetModel();
  }

  void _resetModel() {
    w1 = 0.2;
    w2 = 0.1;
    b = 0;
    iters = 0;
  }

  static Offset _u(Offset p) => Offset((p.dx - 0.5) * 4, (p.dy - 0.5) * 4);
  double _f(Offset p) {
    final u = _u(p);
    return w1 * u.dx + w2 * u.dy + b;
  }

  int _y(LabeledPoint p) => p.label == 1 ? 1 : -1;

  /// Gradient step on the squared-hinge (L2) SVM primal.
  void _step() {
    var g1 = w1, g2 = w2, gb = 0.0, lip = 1.0;
    for (final q in pts) {
      final u = _u(q.p);
      final y = _y(q);
      final m = 1 - y * (w1 * u.dx + w2 * u.dy + b);
      if (m > 0) {
        g1 -= 2 * c * m * y * u.dx;
        g2 -= 2 * c * m * y * u.dy;
        gb -= 2 * c * m * y;
      }
      lip += 2 * c * (u.dx * u.dx + u.dy * u.dy + 1);
    }
    final lr = 1.6 / lip;
    w1 -= lr * g1;
    w2 -= lr * g2;
    b -= lr * gb;
    iters++;
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < 6; i++) {
      _step();
    }
    setState(() {});
  }

  Set<LabeledPoint> get supportVectors => {
    for (final q in pts)
      if (_y(q) * _f(q.p) <= 1.02) q,
  };

  @override
  Widget build(BuildContext context) {
    final norm = math.sqrt(w1 * w1 + w2 * w2);
    final margin = norm < 1e-6 ? double.infinity : 2 / norm / 4; // data units
    final acc = pts.isEmpty ? 0 : pts.where((q) => _y(q) * _f(q.p) > 0).length / pts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.05,
          caption: 'Drag points · tap to add',
          child: LayoutBuilder(
            builder: (context, cst) {
              final size = cst.biggest;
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
                child: CustomPaint(size: size, painter: _SvmPainter(pts, w1, w2, b, supportVectors, _f)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SimControls(
          running: running,
          onPlay: toggleRun,
          onStep: () => setState(() {
            for (var i = 0; i < 20; i++) {
              _step();
            }
          }),
          onReset: () => setState(() {
            running = false;
            _resetModel();
          }),
          extra: [SimButton(icon: Icons.shuffle_rounded, label: 'New data', onTap: () => setState(_seed))],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'C (penalty)',
          value: logC,
          min: -2,
          max: 2,
          format: (v) => c < 1 ? c.toStringAsFixed(2) : c.toStringAsFixed(1),
          onChanged: (v) => setState(() => logC = v),
        ),
        Row(
          children: [
            const Text('Tap adds:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            SegmentPicker<int>(
              items: [(0, 'Class −1', AppColors.classes[0]), (1, 'Class +1', AppColors.classes[1])],
              value: brush,
              onChanged: (v) => setState(() => brush = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MetricRow([
          Metric('Margin 2/‖w‖', margin.isFinite ? margin.toStringAsFixed(3) : '∞'),
          Metric('Support vectors', '${supportVectors.length}', color: AppColors.tip),
          Metric('Accuracy', '${(acc * 100).round()}%', color: AppColors.right),
        ]),
        const SizedBox(height: 10),
        const HintBanner(
          'Ringed points are support vectors. Drag a far-away point — the street barely moves. Drag a ringed one — it shifts.',
          icon: Icons.lightbulb_rounded,
        ),
      ],
    );
  }
}

class _SvmPainter extends CustomPainter {
  final List<LabeledPoint> pts;
  final double w1, w2, b;
  final Set<LabeledPoint> sv;
  final double Function(Offset) f;
  _SvmPainter(this.pts, this.w1, this.w2, this.b, this.sv, this.f);

  /// Endpoints of the line f(x) = level across the canvas, in px.
  List<Offset>? _line(double level, PlotSpace vp) {
    // w1*u + w2*v + b = level, u=(x-.5)*4, v=(y-.5)*4
    if (w2.abs() > 1e-6) {
      Offset at(double x) {
        final u = (x - 0.5) * 4;
        final v = (level - b - w1 * u) / w2;
        return vp.toPx(Offset(x, v / 4 + 0.5));
      }

      return [at(-1), at(2)];
    } else if (w1.abs() > 1e-6) {
      final x = (level - b) / w1 / 4 + 0.5;
      return [vp.toPx(Offset(x, -1)), vp.toPx(Offset(x, 2))];
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    paintField(canvas, size, 30, (x, y) {
      final v = f(Offset(x, y));
      final p = sigmoid(v * 1.6);
      return classBlend(AppColors.classes[0], AppColors.classes[1], p, strength: 0.5);
    });
    paintGrid(canvas, size);
    final vp = PlotSpace(size);
    final mid = _line(0, vp), up = _line(1, vp), dn = _line(-1, vp);
    if (mid != null && up != null && dn != null) {
      final street = Path()
        ..moveTo(up[0].dx, up[0].dy)
        ..lineTo(up[1].dx, up[1].dy)
        ..lineTo(dn[1].dx, dn[1].dy)
        ..lineTo(dn[0].dx, dn[0].dy)
        ..close();
      canvas.drawPath(street, Paint()..color = Colors.white.withValues(alpha: 0.08));
      _dashed(canvas, up[0], up[1], AppColors.classes[1]);
      _dashed(canvas, dn[0], dn[1], AppColors.classes[0]);
      canvas.drawLine(
        mid[0],
        mid[1],
        Paint()
          ..color = Colors.white.withValues(alpha: 0.25)
          ..strokeWidth = 9,
      );
      canvas.drawLine(
        mid[0],
        mid[1],
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2.6,
      );
    }
    for (final q in pts) {
      paintGlowDot(canvas, vp.toPx(q.p), AppColors.classes[q.label], r: 6.5, ring: sv.contains(q));
    }
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2;
    final d = b - a;
    final len = d.distance;
    final dir = d / len;
    for (var s = 0.0; s < len; s += 14) {
      canvas.drawLine(a + dir * s, a + dir * math.min(s + 8, len), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
