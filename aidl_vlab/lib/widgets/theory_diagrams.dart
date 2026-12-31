import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Metadata for a theory figure displayed inside [TheoryDiagramCard].
class TheoryDiagramSpec {
  const TheoryDiagramSpec({
    required this.id,
    required this.caption,
    required this.aspectRatio,
  });

  final String id;
  final String caption;
  final double aspectRatio;
}

const Map<String, TheoryDiagramSpec> theoryDiagramSpecs = {
  'ma1-fig1': TheoryDiagramSpec(
    id: 'ma1-fig1',
    caption: 'Figure 1.1 — Vectors v = (x, y) as points and arrows from the origin',
    aspectRatio: 16 / 9,
  ),
  'ma1-fig2': TheoryDiagramSpec(
    id: 'ma1-fig2',
    caption: 'Figure 1.2 — Basis vectors e₁, e₂ mapped to the columns of A = [2 1; 0 1]',
    aspectRatio: 16 / 9,
  ),
  'ma1-fig4': TheoryDiagramSpec(
    id: 'ma1-fig4',
    caption: 'Figure 1.4 — Determinant as signed area scaling of the unit square',
    aspectRatio: 16 / 9,
  ),
  'ma1-fig6': TheoryDiagramSpec(
    id: 'ma1-fig6',
    caption: 'Figure 1.6 — Matrix composition AB vs BA (order matters)',
    aspectRatio: 16 / 9,
  ),
  'ma2-fig1': TheoryDiagramSpec(
    id: 'ma2-fig1',
    caption: 'Figure 2.1 — Bisection halving bracket [a, b] around root r',
    aspectRatio: 16 / 9,
  ),
  'ma2-fig2': TheoryDiagramSpec(
    id: 'ma2-fig2',
    caption: 'Figure 2.2 — Newton-Raphson tangent step toward the root',
    aspectRatio: 16 / 9,
  ),
  'ma3-fig1': TheoryDiagramSpec(
    id: 'ma3-fig1',
    caption: 'Figure 3.1 — Gradient descent stepping opposite the slope (−η f′(x))',
    aspectRatio: 16 / 9,
  ),
  'ma3-fig3': TheoryDiagramSpec(
    id: 'ma3-fig3',
    caption: 'Figure 3.3 — Quartic double-well f(x) = x⁴/4 − x² + 0.3x with ridge & traps',
    aspectRatio: 16 / 9,
  ),
  'ma4-fig1': TheoryDiagramSpec(
    id: 'ma4-fig1',
    caption: 'Figure 4.1 — Eigenvector v stays on its line: Av = λv',
    aspectRatio: 16 / 9,
  ),
  'ma4-fig5': TheoryDiagramSpec(
    id: 'ma4-fig5',
    caption: 'Figure 4.5 — Symmetric matrix orthogonal eigen-axes (PC1 & PC2)',
    aspectRatio: 16 / 9,
  ),
  'ma5-fig1': TheoryDiagramSpec(
    id: 'ma5-fig1',
    caption: 'Figure 5.1 — Convexity: secant chord stays above the curve',
    aspectRatio: 16 / 9,
  ),
  'ma5-fig5': TheoryDiagramSpec(
    id: 'ma5-fig5',
    caption: 'Figure 5.5 — Ill-conditioned canyon contours (GD zig-zag vs Momentum/Adam)',
    aspectRatio: 16 / 9,
  ),
  'ma6-fig1': TheoryDiagramSpec(
    id: 'ma6-fig1',
    caption: 'Figure 6.1 — Computational graph for L = (w·x + b − y)² (forward & backward)',
    aspectRatio: 16 / 8.5,
  ),
  // ST (Statistics) diagrams
  'st1-fig3': TheoryDiagramSpec(
    id: 'st1-fig3',
    caption: 'Figure ST-1 — PDF f(x) density curve and cumulative CDF F(x)',
    aspectRatio: 16 / 9,
  ),
  'st2-fig8': TheoryDiagramSpec(
    id: 'st2-fig8',
    caption: 'Figure ST-2 — Central Limit Theorem: wide population vs narrow sample-mean bell',
    aspectRatio: 16 / 9,
  ),
  'st3-fig11': TheoryDiagramSpec(
    id: 'st3-fig11',
    caption: 'Figure ST-3 — Hypothesis testing: H₀ vs H₁ with α (Type I) and β (Type II) regions',
    aspectRatio: 16 / 9,
  ),
  'st4-fig15': TheoryDiagramSpec(
    id: 'st4-fig15',
    caption: 'Figure ST-4 — Bootstrap distribution with 2.5%–97.5% percentile confidence interval',
    aspectRatio: 16 / 9,
  ),
  'st5-fig19': TheoryDiagramSpec(
    id: 'st5-fig19',
    caption: 'Figure ST-5 — Bayesian updating: Prior × Likelihood → Posterior',
    aspectRatio: 16 / 9,
  ),
  'st6-fig21': TheoryDiagramSpec(
    id: 'st6-fig21',
    caption: 'Figure ST-6 — Shewhart Control Chart (UCL / CL / LCL & special-cause spike)',
    aspectRatio: 16 / 9,
  ),
  'st7-fig24': TheoryDiagramSpec(
    id: 'st7-fig24',
    caption: 'Figure ST-7 — 2² Full Factorial design space covering all factor combinations',
    aspectRatio: 16 / 9,
  ),
  'st8-fig29': TheoryDiagramSpec(
    id: 'st8-fig29',
    caption: 'Figure ST-8 — Time series decomposition into Trend + Seasonality',
    aspectRatio: 16 / 9,
  ),
  'st9-fig1': TheoryDiagramSpec(
    id: 'st9-fig1',
    caption: 'Figure ST-9 — OLS fitted line minimizing squared vertical residuals eᵢ = yᵢ − ŷᵢ',
    aspectRatio: 16 / 9,
  ),
  // DL (Deep Learning) diagrams
  'dl1-fig1': TheoryDiagramSpec(
    id: 'dl1-fig1',
    caption: 'Figure DL-1 — Optimizer comparison on loss contours (SGD vs Momentum vs Adam)',
    aspectRatio: 16 / 9,
  ),
  'dl2-fig1': TheoryDiagramSpec(
    id: 'dl2-fig1',
    caption: 'Figure DL-2 — Underfitting vs Overfitting: training and validation loss curves',
    aspectRatio: 16 / 9,
  ),
  'dl3-fig1': TheoryDiagramSpec(
    id: 'dl3-fig1',
    caption: 'Figure DL-3 — Autoencoder architecture: Encoder → Bottleneck z → Decoder',
    aspectRatio: 16 / 8.5,
  ),
  'dl4-fig1': TheoryDiagramSpec(
    id: 'dl4-fig1',
    caption: 'Figure DL-4 — 3×3 convolution kernel scanning input into a feature map',
    aspectRatio: 16 / 8.5,
  ),
  'dl5-fig1': TheoryDiagramSpec(
    id: 'dl5-fig1',
    caption: 'Figure DL-5 — CNN image classification pipeline (Conv → Pool → Dense → Softmax)',
    aspectRatio: 16 / 8,
  ),
  'dl6-fig1': TheoryDiagramSpec(
    id: 'dl6-fig1',
    caption: 'Figure DL-6 — Inception multi-scale branch with residual skip connection',
    aspectRatio: 16 / 8.5,
  ),
  'dl7-fig1': TheoryDiagramSpec(
    id: 'dl7-fig1',
    caption: 'Figure DL-7 — Scaled dot-product attention: Softmax(QKᵀ / √dₖ) · V',
    aspectRatio: 16 / 8.5,
  ),
};

/// Responsive native vector figure card rendered inside [TheorySection].
class TheoryDiagramCard extends StatelessWidget {
  const TheoryDiagramCard({super.key, required this.diagramId});

  final String diagramId;

  @override
  Widget build(BuildContext context) {
    final spec = theoryDiagramSpecs[diagramId];
    if (spec == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: spec.aspectRatio,
              child: ColoredBox(
                color: const Color(0xFFFAF7F2),
                child: CustomPaint(
                  painter: _TheoryDiagramPainter(diagramId: diagramId),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            spec.caption,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TheoryDiagramPainter extends CustomPainter {
  const _TheoryDiagramPainter({required this.diagramId});
  final String diagramId;

  static const Color _maroon = AppColors.maroon;
  static const Color _blue = Color(0xFF1D4E89);
  static const Color _emerald = Color(0xFF047857);
  static const Color _slate = Color(0xFF94A3B8);
  static const Color _grid = Color(0xFFE2E8F0);
  static const Color _ink = Color(0xFF1E293B);

  @override
  void paint(Canvas canvas, Size size) {
    switch (diagramId) {
      case 'ma1-fig1':
        _paintMa1Vectors(canvas, size);
      case 'ma1-fig2':
        _paintMa1BasisTransform(canvas, size);
      case 'ma1-fig4':
        _paintMa1Determinant(canvas, size);
      case 'ma1-fig6':
        _paintMa1Composition(canvas, size);
      case 'ma2-fig1':
        _paintMa2Bisection(canvas, size);
      case 'ma2-fig2':
        _paintMa2Newton(canvas, size);
      case 'ma3-fig1':
        _paintMa3GdStep(canvas, size);
      case 'ma3-fig3':
        _paintMa3Quartic(canvas, size);
      case 'ma4-fig1':
        _paintMa4Eigenvector(canvas, size);
      case 'ma4-fig5':
        _paintMa4Symmetric(canvas, size);
      case 'ma5-fig1':
        _paintMa5Convex(canvas, size);
      case 'ma5-fig5':
        _paintMa5Canyon(canvas, size);
      case 'ma6-fig1':
        _paintMa6Graph(canvas, size);
      case 'st1-fig3':
        _paintSt1PdfCdf(canvas, size);
      case 'st2-fig8':
        _paintSt2Clt(canvas, size);
      case 'st3-fig11':
        _paintSt3HypTest(canvas, size);
      case 'st4-fig15':
        _paintSt4Bootstrap(canvas, size);
      case 'st5-fig19':
        _paintSt5Bayes(canvas, size);
      case 'st6-fig21':
        _paintSt6ControlChart(canvas, size);
      case 'st7-fig24':
        _paintSt7Factorial(canvas, size);
      case 'st8-fig29':
        _paintSt8TimeSeries(canvas, size);
      case 'st9-fig1':
        _paintSt9Ols(canvas, size);
      case 'dl1-fig1':
        _paintMa5Canyon(canvas, size);
      case 'dl2-fig1':
        _paintDl2Overfit(canvas, size);
      case 'dl3-fig1':
        _paintDl3Autoencoder(canvas, size);
      case 'dl4-fig1':
        _paintDl4Conv(canvas, size);
      case 'dl5-fig1':
        _paintDl5CnnPipeline(canvas, size);
      case 'dl6-fig1':
        _paintDl6InceptionSkip(canvas, size);
      case 'dl7-fig1':
        _paintDl7Attention(canvas, size);
    }
  }

  void _drawGridAndAxes(Canvas canvas, Size size, Offset origin, double step) {
    final gPaint = Paint()
      ..color = _grid
      ..strokeWidth = 1;
    for (var x = origin.dx % step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gPaint);
    }
    for (var y = origin.dy % step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gPaint);
    }
    final aPaint = Paint()
      ..color = _slate
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, origin.dy), Offset(size.width, origin.dy), aPaint);
    canvas.drawLine(Offset(origin.dx, 0), Offset(origin.dx, size.height), aPaint);
  }

  void _drawArrow(Canvas canvas, Offset from, Offset to, Color color, {double stroke = 2.4}) {
    final p = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, p);
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const head = 8.0;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(to.dx - head * math.cos(angle - 0.45), to.dy - head * math.sin(angle - 0.45))
      ..lineTo(to.dx - head * math.cos(angle + 0.45), to.dy - head * math.sin(angle + 0.45))
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawText(Canvas canvas, String text, Offset pos, Color color, {double size = 10.5, bool bold = true}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: bold ? FontWeight.w700 : FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  void _paintMa1Vectors(Canvas canvas, Size size) {
    final o = Offset(size.width * 0.25, size.height * 0.78);
    final s = math.min(size.width, size.height) * 0.14;
    _drawGridAndAxes(canvas, size, o, s);
    final v = Offset(o.dx + 3 * s, o.dy - 2 * s);
    final u = Offset(o.dx + 1.5 * s, o.dy - 3.2 * s);
    _drawArrow(canvas, o, v, _maroon);
    _drawArrow(canvas, o, u, _blue);
    _drawText(canvas, 'v = (3, 2)', Offset(v.dx + 4, v.dy - 6), _maroon);
    _drawText(canvas, 'u = (1.5, 3.2)', Offset(u.dx + 4, u.dy - 8), _blue);
    _drawText(canvas, '(0,0)', Offset(o.dx - 28, o.dy + 4), _ink, size: 9.5, bold: false);
  }

  void _paintMa1BasisTransform(Canvas canvas, Size size) {
    final o = Offset(size.width * 0.2, size.height * 0.78);
    final s = math.min(size.width, size.height) * 0.16;
    _drawGridAndAxes(canvas, size, o, s);

    // Transformed parallelogram for A = [2 1; 0 1]
    final ae1 = Offset(o.dx + 2 * s, o.dy);
    final ae2 = Offset(o.dx + s, o.dy - s);
    final sum = Offset(o.dx + 3 * s, o.dy - s);
    final para = Path()
      ..moveTo(o.dx, o.dy)
      ..lineTo(ae1.dx, ae1.dy)
      ..lineTo(sum.dx, sum.dy)
      ..lineTo(ae2.dx, ae2.dy)
      ..close();
    canvas.drawPath(para, Paint()..color = _maroon.withValues(alpha: 0.14));
    canvas.drawPath(para, Paint()..color = _maroon.withValues(alpha: 0.55)..style = PaintingStyle.stroke..strokeWidth = 1.4);

    _drawArrow(canvas, o, ae1, _maroon);
    _drawArrow(canvas, o, ae2, _blue);
    _drawText(canvas, 'Ae₁ = (2, 0)', Offset(ae1.dx - 16, ae1.dy + 6), _maroon, size: 10);
    _drawText(canvas, 'Ae₂ = (1, 1)', Offset(ae2.dx - 20, ae2.dy - 18), _blue, size: 10);
    _drawText(canvas, 'Area = det(A) = 2', Offset(size.width * 0.52, size.height * 0.16), _ink, size: 11);
  }

  void _paintMa1Determinant(Canvas canvas, Size size) {
    final midX = size.width * 0.5;
    final y0 = size.height * 0.76;
    final s = math.min(size.width * 0.12, size.height * 0.36);

    // Left: unit square (det = 1)
    final r1 = Rect.fromLTWH(size.width * 0.14, y0 - s, s, s);
    canvas.drawRect(r1, Paint()..color = _blue.withValues(alpha: 0.18));
    canvas.drawRect(r1, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2);
    _drawText(canvas, 'Unit Square\nArea = 1', Offset(r1.left, r1.bottom + 6), _blue, size: 10);

    _drawArrow(canvas, Offset(midX - 24, y0 - s / 2), Offset(midX + 18, y0 - s / 2), _ink, stroke: 2);

    // Right: scaled parallelogram (det = 2)
    final o2 = Offset(size.width * 0.6, y0);
    final para = Path()
      ..moveTo(o2.dx, o2.dy)
      ..lineTo(o2.dx + s * 1.9, o2.dy)
      ..lineTo(o2.dx + s * 2.5, o2.dy - s * 1.05)
      ..lineTo(o2.dx + s * 0.6, o2.dy - s * 1.05)
      ..close();
    canvas.drawPath(para, Paint()..color = _maroon.withValues(alpha: 0.2));
    canvas.drawPath(para, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2);
    _drawText(canvas, 'Scaled Parallelogram\nArea = |det A| = 2', Offset(o2.dx, o2.dy + 6), _maroon, size: 10);
  }

  void _paintMa1Composition(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final boxW = w * 0.24;
    final boxH = h * 0.26;

    void drawFlow(double cy, String b1, String b2, String out, Color c) {
      final x1 = w * 0.08;
      final x2 = w * 0.38;
      final x3 = w * 0.68;
      for (final pair in [(x1, b1), (x2, b2), (x3, out)]) {
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(pair.$1, cy - boxH / 2, boxW, boxH), const Radius.circular(8));
        canvas.drawRRect(r, Paint()..color = Colors.white);
        canvas.drawRRect(r, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 1.6);
        _drawText(canvas, pair.$2, Offset(pair.$1 + 8, cy - 7), c, size: 9.5);
      }
      _drawArrow(canvas, Offset(x1 + boxW + 2, cy), Offset(x2 - 2, cy), c, stroke: 1.8);
      _drawArrow(canvas, Offset(x2 + boxW + 2, cy), Offset(x3 - 2, cy), c, stroke: 1.8);
    }

    drawFlow(h * 0.32, 'Rotate B', 'Shear A', 'AB = [1 −1; 1 0]', _maroon);
    drawFlow(h * 0.70, 'Shear A', 'Rotate B', 'BA = [0 −1; 1 1]', _blue);
    _drawText(canvas, 'AB ≠ BA (order matters)', Offset(w * 0.34, h * 0.06), _ink, size: 11);
  }

  void _paintMa2Bisection(Canvas canvas, Size size) {
    final padX = 28.0;
    final yMid = size.height * 0.56;
    final w = size.width - 2 * padX;
    canvas.drawLine(Offset(padX, yMid), Offset(size.width - padX, yMid), Paint()..color = _slate..strokeWidth = 1.4);

    // Bracket shading
    final aX = padX + w * 0.15;
    final bX = padX + w * 0.85;
    final cX = (aX + bX) / 2;
    canvas.drawRect(Rect.fromLTWH(aX, 16, bX - aX, size.height - 36), Paint()..color = _blue.withValues(alpha: 0.08));

    final path = Path();
    for (var i = 0; i <= 60; i++) {
      final t = i / 60.0;
      final x = padX + t * w;
      final fx = (t - 0.58) * 3.0;
      final y = yMid - fx * (size.height * 0.25);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2.4);

    for (final pt in [(aX, 'a'), (cX, 'c=(a+b)/2'), (bX, 'b')]) {
      canvas.drawLine(Offset(pt.$1, 20), Offset(pt.$1, size.height - 24), Paint()..color = _blue.withValues(alpha: 0.5)..strokeWidth = 1.2);
      _drawText(canvas, pt.$2, Offset(pt.$1 - 8, size.height - 20), _blue, size: 9.5);
    }
  }

  void _paintMa2Newton(Canvas canvas, Size size) {
    final padX = 28.0;
    final yBase = size.height * 0.72;
    final w = size.width - 2 * padX;
    canvas.drawLine(Offset(padX, yBase), Offset(size.width - padX, yBase), Paint()..color = _slate..strokeWidth = 1.4);

    double fx(double t) => (t * t * 3.6 - 0.9);
    Offset toPx(double t, double val) => Offset(padX + t * w, yBase - val * size.height * 0.24);

    final path = Path();
    for (var i = 0; i <= 60; i++) {
      final t = i / 60.0;
      final p = toPx(t, fx(t));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2.4);

    const t0 = 0.82;
    final f0 = fx(t0);
    final df0 = 2 * t0 * 3.6;
    final t1 = t0 - f0 / df0;
    final p0 = toPx(t0, f0);
    final p1 = toPx(t1, 0);
    final p0x = toPx(t0, 0);

    canvas.drawLine(p0x, p0, Paint()..color = _slate..strokeWidth = 1.2);
    canvas.drawLine(p0, p1, Paint()..color = _blue..strokeWidth = 2.2);
    canvas.drawCircle(p0, 4, Paint()..color = _maroon);
    canvas.drawCircle(p1, 4, Paint()..color = _emerald);
    _drawText(canvas, 'x₀', Offset(p0x.dx - 6, yBase + 5), _ink, size: 10);
    _drawText(canvas, 'x₁ (tangent hit)', Offset(p1.dx - 24, yBase + 5), _emerald, size: 9.5);
  }

  void _paintMa3GdStep(Canvas canvas, Size size) {
    final padX = 28.0;
    final yBase = size.height * 0.78;
    final w = size.width - 2 * padX;
    final path = Path();
    Offset toPx(double x) {
      final y = 0.45 * x * x;
      return Offset(padX + (x + 2) / 4 * w, yBase - y * size.height * 0.34);
    }

    for (var i = 0; i <= 60; i++) {
      final x = -2.0 + (i / 60.0) * 4.0;
      final p = toPx(x);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2.4);

    final p0 = toPx(1.45);
    final p1 = toPx(0.85);
    final p2 = toPx(0.45);
    _drawArrow(canvas, p0, p1, _maroon, stroke: 2.2);
    _drawArrow(canvas, p1, p2, _maroon, stroke: 2.2);
    canvas.drawCircle(toPx(0), 4.5, Paint()..color = _emerald);
    _drawText(canvas, 'xₖ₊₁ = xₖ − η f′(xₖ)', Offset(size.width * 0.30, 14), _maroon, size: 10.5);
    _drawText(canvas, 'min', Offset(toPx(0).dx - 10, yBase + 5), _emerald, size: 9.5);
  }

  void _paintMa3Quartic(Canvas canvas, Size size) {
    final padX = 24.0;
    final w = size.width - 2 * padX;
    Offset toPx(double x) {
      final y = math.pow(x, 4) / 4.0 - x * x + 0.3 * x;
      return Offset(
        padX + (x + 2.2) / 4.4 * w,
        size.height * 0.42 - y * size.height * 0.25,
      );
    }

    final path = Path();
    for (var i = 0; i <= 80; i++) {
      final x = -2.2 + (i / 80.0) * 4.4;
      final p = toPx(x);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2.4);

    final gMin = toPx(-1.484);
    final ridge = toPx(0.152);
    final lMin = toPx(1.332);
    canvas.drawCircle(gMin, 5, Paint()..color = _emerald);
    canvas.drawCircle(ridge, 4.5, Paint()..color = const Color(0xFFD97706));
    canvas.drawCircle(lMin, 5, Paint()..color = _maroon);
    _drawText(canvas, 'Global min', Offset(gMin.dx - 24, gMin.dy + 8), _emerald, size: 9);
    _drawText(canvas, 'Ridge', Offset(ridge.dx - 14, ridge.dy - 16), const Color(0xFFD97706), size: 9);
    _drawText(canvas, 'Local trap', Offset(lMin.dx - 22, lMin.dy + 8), _maroon, size: 9);
  }

  void _paintMa4Eigenvector(Canvas canvas, Size size) {
    final o = Offset(size.width * 0.28, size.height * 0.72);
    final s = math.min(size.width, size.height) * 0.16;
    _drawGridAndAxes(canvas, size, o, s);

    final v = Offset(o.dx + 1.4 * s, o.dy - 1.4 * s);
    final av = Offset(o.dx + 2.8 * s, o.dy - 2.8 * s);
    canvas.drawLine(o, av, Paint()..color = _maroon.withValues(alpha: 0.25)..strokeWidth = 8);
    _drawArrow(canvas, o, av, _maroon, stroke: 2.2);
    _drawArrow(canvas, o, v, _blue, stroke: 2.6);
    _drawText(canvas, 'v', Offset(v.dx - 12, v.dy - 10), _blue);
    _drawText(canvas, 'Av = λv (same line)', Offset(av.dx - 70, av.dy - 16), _maroon, size: 10);
  }

  void _paintMa4Symmetric(Canvas canvas, Size size) {
    final o = Offset(size.width * 0.5, size.height * 0.5);
    final rx = size.width * 0.28;
    final ry = size.height * 0.14;
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(-0.48);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), Paint()..color = _blue.withValues(alpha: 0.14));
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 1.6);
    _drawArrow(canvas, Offset.zero, Offset(rx * 0.9, 0), _maroon);
    _drawArrow(canvas, Offset.zero, Offset(0, -ry * 0.9), _emerald);
    canvas.restore();
    _drawText(canvas, 'PC1 (λ₁)', Offset(o.dx + rx * 0.55, o.dy - 36), _maroon, size: 10);
    _drawText(canvas, 'PC2 (λ₂) ⊥ PC1', Offset(o.dx - 76, o.dy - 46), _emerald, size: 10);
  }

  void _paintMa5Convex(Canvas canvas, Size size) {
    final padX = 28.0;
    final yBase = size.height * 0.80;
    final w = size.width - 2 * padX;
    Offset toPx(double x) => Offset(padX + (x + 1.8) / 3.6 * w, yBase - 0.35 * x * x * size.height * 0.52);

    final path = Path();
    for (var i = 0; i <= 60; i++) {
      final x = -1.8 + (i / 60.0) * 3.6;
      final p = toPx(x);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2.4);

    final pa = toPx(-1.3);
    final pb = toPx(1.2);
    canvas.drawLine(pa, pb, Paint()..color = _maroon..strokeWidth = 2.0);
    canvas.drawCircle(pa, 4, Paint()..color = _maroon);
    canvas.drawCircle(pb, 4, Paint()..color = _maroon);
    _drawText(canvas, 'Chord stays ≥ f(x)', Offset(size.width * 0.30, size.height * 0.14), _maroon, size: 10.5);
  }

  void _paintMa5Canyon(Canvas canvas, Size size) {
    final o = Offset(size.width * 0.5, size.height * 0.5);
    for (var i = 1; i <= 4; i++) {
      canvas.drawOval(
        Rect.fromCenter(center: o, width: size.width * 0.19 * i, height: size.height * 0.10 * i),
        Paint()..color = _slate.withValues(alpha: 0.45)..style = PaintingStyle.stroke..strokeWidth = 1.2,
      );
    }
    final zig = Path()
      ..moveTo(size.width * 0.16, size.height * 0.28)
      ..lineTo(size.width * 0.24, size.height * 0.68)
      ..lineTo(size.width * 0.32, size.height * 0.34)
      ..lineTo(size.width * 0.40, size.height * 0.60)
      ..lineTo(o.dx, o.dy);
    canvas.drawPath(zig, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2.0);
    final smooth = Path()
      ..moveTo(size.width * 0.16, size.height * 0.28)
      ..quadraticBezierTo(size.width * 0.30, size.height * 0.46, o.dx, o.dy);
    canvas.drawPath(smooth, Paint()..color = _emerald..style = PaintingStyle.stroke..strokeWidth = 2.2);
    _drawText(canvas, 'GD zig-zag', Offset(size.width * 0.14, size.height * 0.74), _maroon, size: 9.5);
    _drawText(canvas, 'Momentum / Adam', Offset(size.width * 0.58, size.height * 0.74), _emerald, size: 9.5);
  }

  void _paintMa6Graph(Canvas canvas, Size size) {
    final y = size.height * 0.48;
    final nodes = [
      (size.width * 0.14, '×', 'u=wx'),
      (size.width * 0.38, '+', 'z=u+b'),
      (size.width * 0.62, '−y', 'e=z−y'),
      (size.width * 0.86, '(·)²', 'L=e²'),
    ];
    for (var i = 0; i < nodes.length - 1; i++) {
      _drawArrow(canvas, Offset(nodes[i].$1 + 18, y - 5), Offset(nodes[i + 1].$1 - 18, y - 5), _blue, stroke: 1.8);
      _drawArrow(canvas, Offset(nodes[i + 1].$1 - 18, y + 6), Offset(nodes[i].$1 + 18, y + 6), _maroon, stroke: 1.8);
    }
    for (final n in nodes) {
      canvas.drawCircle(Offset(n.$1, y), 18, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(n.$1, y), 18, Paint()..color = _ink..style = PaintingStyle.stroke..strokeWidth = 1.6);
      _drawText(canvas, n.$2, Offset(n.$1 - 8, y - 7), _ink, size: 10);
      _drawText(canvas, n.$3, Offset(n.$1 - 18, y + 24), _blue, size: 9);
    }
    _drawText(canvas, 'Forward →', Offset(size.width * 0.12, 10), _blue, size: 10);
    _drawText(canvas, '← Backward (∂L/∂·)', Offset(size.width * 0.52, 10), _maroon, size: 10);
  }

  void _paintGaussian(
    Canvas canvas,
    Size size, {
    required double mu,
    required double sigma,
    required Color color,
    bool fill = false,
    double scaleY = 0.62,
  }) {
    final padX = 24.0;
    final yBase = size.height * 0.80;
    final w = size.width - 2 * padX;
    final path = Path();
    final fillPath = Path()..moveTo(padX, yBase);
    for (var i = 0; i <= 80; i++) {
      final t = i / 80.0;
      final x = padX + t * w;
      final z = (t - mu) / sigma;
      final g = math.exp(-0.5 * z * z);
      final y = yBase - g * size.height * scaleY;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      fillPath.lineTo(x, y);
    }
    fillPath.lineTo(size.width - padX, yBase);
    fillPath.close();
    if (fill) {
      canvas.drawPath(fillPath, Paint()..color = color.withValues(alpha: 0.16));
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.2);
  }

  void _paintSt1PdfCdf(Canvas canvas, Size size) {
    final yBase = size.height * 0.80;
    canvas.drawLine(Offset(24, yBase), Offset(size.width - 24, yBase), Paint()..color = _slate..strokeWidth = 1.2);
    _paintGaussian(canvas, size, mu: 0.5, sigma: 0.16, color: _maroon, fill: true, scaleY: 0.56);
    // CDF S-curve
    final padX = 24.0;
    final w = size.width - 2 * padX;
    final cdf = Path();
    for (var i = 0; i <= 60; i++) {
      final t = i / 60.0;
      final s = 1.0 / (1.0 + math.exp(-(t - 0.5) * 11.0));
      final p = Offset(padX + t * w, yBase - s * size.height * 0.58);
      if (i == 0) {
        cdf.moveTo(p.dx, p.dy);
      } else {
        cdf.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(cdf, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2.2);
    _drawText(canvas, 'PDF f(x)', Offset(size.width * 0.42, 16), _maroon, size: 10);
    _drawText(canvas, 'CDF F(x)', Offset(size.width * 0.72, 22), _blue, size: 10);
  }

  void _paintSt2Clt(Canvas canvas, Size size) {
    final yBase = size.height * 0.80;
    canvas.drawLine(Offset(24, yBase), Offset(size.width - 24, yBase), Paint()..color = _slate..strokeWidth = 1.2);
    _paintGaussian(canvas, size, mu: 0.5, sigma: 0.24, color: _slate, fill: true, scaleY: 0.34);
    _paintGaussian(canvas, size, mu: 0.5, sigma: 0.08, color: _maroon, fill: true, scaleY: 0.64);
    _drawText(canvas, 'Sample means x̄ (SE = σ/√n)', Offset(size.width * 0.28, 12), _maroon, size: 9.5);
    _drawText(canvas, 'Population (σ)', Offset(size.width * 0.64, size.height * 0.52), _ink, size: 9.5);
  }

  void _paintSt3HypTest(Canvas canvas, Size size) {
    final yBase = size.height * 0.80;
    canvas.drawLine(Offset(24, yBase), Offset(size.width - 24, yBase), Paint()..color = _slate..strokeWidth = 1.2);
    _paintGaussian(canvas, size, mu: 0.38, sigma: 0.14, color: _blue, fill: true, scaleY: 0.56);
    _paintGaussian(canvas, size, mu: 0.64, sigma: 0.14, color: _maroon, fill: true, scaleY: 0.56);
    final critX = size.width * 0.52;
    canvas.drawLine(Offset(critX, 18), Offset(critX, yBase), Paint()..color = _ink..strokeWidth = 1.5);
    _drawText(canvas, 'H₀', Offset(size.width * 0.34, 18), _blue, size: 10);
    _drawText(canvas, 'H₁', Offset(size.width * 0.62, 18), _maroon, size: 10);
    _drawText(canvas, 'Critical', Offset(critX - 18, yBase + 4), _ink, size: 9);
  }

  void _paintSt4Bootstrap(Canvas canvas, Size size) {
    final yBase = size.height * 0.80;
    final padX = 28.0;
    final w = size.width - 2 * padX;
    const bars = [0.1, 0.22, 0.42, 0.68, 0.92, 1.0, 0.88, 0.62, 0.38, 0.18, 0.08];
    final bw = w / bars.length;
    for (var i = 0; i < bars.length; i++) {
      final inCi = i >= 2 && i <= 8;
      final bh = bars[i] * size.height * 0.56;
      canvas.drawRect(
        Rect.fromLTWH(padX + i * bw + 2, yBase - bh, bw - 4, bh),
        Paint()..color = inCi ? _maroon.withValues(alpha: 0.72) : _slate.withValues(alpha: 0.45),
      );
    }
    _drawText(canvas, '95% Bootstrap CI', Offset(size.width * 0.34, 14), _maroon, size: 10);
  }

  void _paintSt5Bayes(Canvas canvas, Size size) {
    final yBase = size.height * 0.80;
    canvas.drawLine(Offset(24, yBase), Offset(size.width - 24, yBase), Paint()..color = _slate..strokeWidth = 1.2);
    _paintGaussian(canvas, size, mu: 0.32, sigma: 0.16, color: _slate, fill: true, scaleY: 0.42);
    _paintGaussian(canvas, size, mu: 0.68, sigma: 0.11, color: _blue, fill: true, scaleY: 0.56);
    _paintGaussian(canvas, size, mu: 0.54, sigma: 0.09, color: _maroon, fill: true, scaleY: 0.64);
    _drawText(canvas, 'Prior', Offset(size.width * 0.22, size.height * 0.30), _ink, size: 9.5);
    _drawText(canvas, 'Posterior', Offset(size.width * 0.46, 12), _maroon, size: 10);
    _drawText(canvas, 'Likelihood', Offset(size.width * 0.68, size.height * 0.22), _blue, size: 9.5);
  }

  void _paintSt6ControlChart(Canvas canvas, Size size) {
    final padX = 28.0;
    final w = size.width - 2 * padX;
    final ucl = size.height * 0.24;
    final cl = size.height * 0.52;
    final lcl = size.height * 0.80;
    canvas.drawLine(Offset(padX, ucl), Offset(size.width - padX, ucl), Paint()..color = _maroon..strokeWidth = 1.4);
    canvas.drawLine(Offset(padX, cl), Offset(size.width - padX, cl), Paint()..color = _emerald..strokeWidth = 1.4);
    canvas.drawLine(Offset(padX, lcl), Offset(size.width - padX, lcl), Paint()..color = _maroon..strokeWidth = 1.4);
    const vals = [0.54, 0.46, 0.58, 0.49, 0.42, 0.14, 0.51, 0.56, 0.48];
    final path = Path();
    for (var i = 0; i < vals.length; i++) {
      final p = Offset(padX + (i / (vals.length - 1)) * w, size.height * vals[i]);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawCircle(p, i == 5 ? 5 : 3.5, Paint()..color = i == 5 ? _maroon : _blue);
    }
    canvas.drawPath(path, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 1.8);
    _drawText(canvas, 'UCL (+3σ)', Offset(padX + 2, ucl - 14), _maroon, size: 9);
    _drawText(canvas, 'CL', Offset(padX + 2, cl - 14), _emerald, size: 9);
    _drawText(canvas, 'LCL (−3σ)', Offset(padX + 2, lcl + 2), _maroon, size: 9);
  }

  void _paintSt7Factorial(Canvas canvas, Size size) {
    final s = math.min(size.width * 0.36, size.height * 0.52);
    final r = Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: s, height: s);
    canvas.drawRect(r, Paint()..color = _blue.withValues(alpha: 0.10));
    canvas.drawRect(r, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2);
    for (final pt in [
      (r.topLeft, '(−1, +1)'),
      (r.topRight, '(+1, +1)'),
      (r.bottomLeft, '(−1, −1)'),
      (r.bottomRight, '(+1, −1)'),
    ]) {
      canvas.drawCircle(pt.$1, 5.5, Paint()..color = _maroon);
      _drawText(canvas, pt.$2, Offset(pt.$1.dx - 20, pt.$1.dy + (pt.$1.dy < size.height / 2 ? -18 : 8)), _ink, size: 9.5);
    }
  }

  void _paintSt8TimeSeries(Canvas canvas, Size size) {
    final padX = 28.0;
    final w = size.width - 2 * padX;
    final trend = Path();
    final series = Path();
    for (var i = 0; i <= 60; i++) {
      final t = i / 60.0;
      final x = padX + t * w;
      final ty = size.height * (0.72 - 0.36 * t);
      final sy = ty - math.sin(t * math.pi * 6) * size.height * 0.14;
      if (i == 0) {
        trend.moveTo(x, ty);
        series.moveTo(x, sy);
      } else {
        trend.lineTo(x, ty);
        series.lineTo(x, sy);
      }
    }
    canvas.drawPath(trend, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2.0);
    canvas.drawPath(series, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2.0);
    _drawText(canvas, 'Trend + Seasonality', Offset(padX + 6, 12), _blue, size: 10);
  }

  void _paintSt9Ols(Canvas canvas, Size size) {
    final padX = 28.0;
    final yBase = size.height * 0.80;
    final w = size.width - 2 * padX;
    canvas.drawLine(Offset(padX, yBase), Offset(size.width - padX, yBase), Paint()..color = _slate..strokeWidth = 1.2);
    final pStart = Offset(padX, size.height * 0.72);
    final pEnd = Offset(size.width - padX, size.height * 0.22);
    canvas.drawLine(pStart, pEnd, Paint()..color = _blue..strokeWidth = 2.4);
    for (final pt in [(0.15, 0.56), (0.30, 0.59), (0.48, 0.38), (0.65, 0.44), (0.82, 0.24)]) {
      final px = padX + pt.$1 * w;
      final py = size.height * pt.$2;
      final ly = pStart.dy + (pEnd.dy - pStart.dy) * pt.$1;
      canvas.drawLine(Offset(px, py), Offset(px, ly), Paint()..color = _maroon..strokeWidth = 1.4);
      canvas.drawCircle(Offset(px, py), 4.5, Paint()..color = _maroon);
    }
    _drawText(canvas, 'ŷ = β₀ + β₁x', Offset(size.width * 0.52, 16), _blue, size: 10);
  }

  void _paintDl2Overfit(Canvas canvas, Size size) {
    final padX = 28.0;
    final yBase = size.height * 0.80;
    final w = size.width - 2 * padX;
    final train = Path();
    final val = Path();
    for (var i = 0; i <= 60; i++) {
      final t = i / 60.0;
      final x = padX + t * w;
      final tr = yBase - (0.62 * math.exp(-3.2 * t) + 0.06) * size.height * 0.9;
      final va = yBase - (0.52 * math.exp(-4.0 * t) + 0.14 + 0.65 * math.pow(math.max(0.0, t - 0.42), 1.8)) * size.height * 0.9;
      if (i == 0) {
        train.moveTo(x, tr);
        val.moveTo(x, va);
      } else {
        train.lineTo(x, tr);
        val.lineTo(x, va);
      }
    }
    canvas.drawPath(train, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 2.2);
    canvas.drawPath(val, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2.2);
    _drawText(canvas, 'Train loss', Offset(size.width * 0.64, size.height * 0.70), _blue, size: 9.5);
    _drawText(canvas, 'Val loss (overfit ↑)', Offset(size.width * 0.55, size.height * 0.20), _maroon, size: 9.5);
  }

  void _paintDl3Autoencoder(Canvas canvas, Size size) {
    final cy = size.height * 0.50;
    final blocks = [
      (size.width * 0.14, 0.58, 'Input x', _blue),
      (size.width * 0.34, 0.38, 'Enc', _slate),
      (size.width * 0.50, 0.22, 'z', _maroon),
      (size.width * 0.66, 0.38, 'Dec', _slate),
      (size.width * 0.86, 0.58, 'Output x̂', _emerald),
    ];
    for (var i = 0; i < blocks.length - 1; i++) {
      _drawArrow(canvas, Offset(blocks[i].$1 + 18, cy), Offset(blocks[i + 1].$1 - 18, cy), _ink, stroke: 1.5);
    }
    for (final b in blocks) {
      final h = size.height * b.$2;
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(b.$1, cy), width: 32, height: h), const Radius.circular(6));
      canvas.drawRRect(r, Paint()..color = b.$4.withValues(alpha: 0.20));
      canvas.drawRRect(r, Paint()..color = b.$4..style = PaintingStyle.stroke..strokeWidth = 1.8);
      _drawText(canvas, b.$3, Offset(b.$1 - 16, cy + h / 2 + 4), _ink, size: 9);
    }
  }

  void _paintDl4Conv(Canvas canvas, Size size) {
    final cs = math.min(size.height * 0.13, 20.0);
    final ox = size.width * 0.14;
    final oy = (size.height - 5 * cs) / 2;
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < 5; c++) {
        final inKernel = r >= 1 && r <= 3 && c >= 1 && c <= 3;
        canvas.drawRect(
          Rect.fromLTWH(ox + c * cs, oy + r * cs, cs, cs),
          Paint()..color = inKernel ? _maroon.withValues(alpha: 0.22) : Colors.white,
        );
        canvas.drawRect(
          Rect.fromLTWH(ox + c * cs, oy + r * cs, cs, cs),
          Paint()..color = inKernel ? _maroon : _slate..style = PaintingStyle.stroke..strokeWidth = 1.0,
        );
      }
    }
    _drawArrow(canvas, Offset(ox + 5 * cs + 10, size.height / 2), Offset(size.width * 0.62, size.height / 2), _ink, stroke: 2);
    final ox2 = size.width * 0.66;
    final oy2 = (size.height - 3 * cs) / 2;
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        canvas.drawRect(
          Rect.fromLTWH(ox2 + c * cs, oy2 + r * cs, cs, cs),
          Paint()..color = _blue.withValues(alpha: r == 1 && c == 1 ? 0.35 : 0.12),
        );
        canvas.drawRect(
          Rect.fromLTWH(ox2 + c * cs, oy2 + r * cs, cs, cs),
          Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 1.0,
        );
      }
    }
    _drawText(canvas, 'Input + 3×3 Kernel', Offset(ox, oy + 5 * cs + 5), _maroon, size: 9.5);
    _drawText(canvas, 'Feature Map', Offset(ox2 - 4, oy2 + 3 * cs + 5), _blue, size: 9.5);
  }

  void _paintDl5CnnPipeline(Canvas canvas, Size size) {
    final cy = size.height * 0.50;
    final stages = ['Conv', 'ReLU', 'Pool', 'Dense', 'Softmax'];
    final bw = size.width * 0.15;
    final gap = size.width * 0.035;
    final startX = (size.width - (stages.length * bw + (stages.length - 1) * gap)) / 2;
    for (var i = 0; i < stages.length; i++) {
      final x = startX + i * (bw + gap);
      final c = i == stages.length - 1 ? _maroon : _blue;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, cy - 22, bw, 44), const Radius.circular(7));
      canvas.drawRRect(r, Paint()..color = c.withValues(alpha: 0.14));
      canvas.drawRRect(r, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 1.6);
      _drawText(canvas, stages[i], Offset(x + 4, cy - 6), c, size: 9.5);
      if (i < stages.length - 1) {
        _drawArrow(canvas, Offset(x + bw + 1, cy), Offset(x + bw + gap - 1, cy), _ink, stroke: 1.4);
      }
    }
  }

  void _paintDl6InceptionSkip(Canvas canvas, Size size) {
    final cy = size.height * 0.52;
    final xIn = size.width * 0.14;
    final xOut = size.width * 0.86;
    final ys = [size.height * 0.28, cy, size.height * 0.76];
    final labels = ['1×1 Conv', '3×3 Conv', '5×5 Conv'];
    for (var i = 0; i < 3; i++) {
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(size.width * 0.50, ys[i]), width: 76, height: 24), const Radius.circular(6));
      canvas.drawRRect(r, Paint()..color = _blue.withValues(alpha: 0.14));
      canvas.drawRRect(r, Paint()..color = _blue..style = PaintingStyle.stroke..strokeWidth = 1.4);
      _drawText(canvas, labels[i], Offset(size.width * 0.50 - 24, ys[i] - 6), _blue, size: 9);
      canvas.drawLine(Offset(xIn, cy), Offset(r.left, ys[i]), Paint()..color = _slate..strokeWidth = 1.2);
      canvas.drawLine(Offset(r.right, ys[i]), Offset(xOut, cy), Paint()..color = _slate..strokeWidth = 1.2);
    }
    // Skip connection arc
    final skip = Path()
      ..moveTo(xIn, cy)
      ..quadraticBezierTo(size.width * 0.50, 6, xOut, cy);
    canvas.drawPath(skip, Paint()..color = _maroon..style = PaintingStyle.stroke..strokeWidth = 2.0);
    _drawText(canvas, 'Residual Skip (+x)', Offset(size.width * 0.36, 4), _maroon, size: 9.5);
  }

  void _paintDl7Attention(Canvas canvas, Size size) {
    final cy = size.height * 0.52;
    final steps = [('Q·Kᵀ', _blue), ('/ √dₖ', _slate), ('Softmax', _maroon), ('× V', _emerald)];
    final bw = size.width * 0.18;
    final gap = size.width * 0.05;
    final startX = (size.width - (steps.length * bw + (steps.length - 1) * gap)) / 2;
    for (var i = 0; i < steps.length; i++) {
      final x = startX + i * (bw + gap);
      final c = steps[i].$2;
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, cy - 22, bw, 44), const Radius.circular(8));
      canvas.drawRRect(r, Paint()..color = c.withValues(alpha: 0.14));
      canvas.drawRRect(r, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 1.8);
      _drawText(canvas, steps[i].$1, Offset(x + 8, cy - 6), c, size: 10);
      if (i < steps.length - 1) {
        _drawArrow(canvas, Offset(x + bw + 2, cy), Offset(x + bw + gap - 2, cy), _ink, stroke: 1.5);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TheoryDiagramPainter oldDelegate) =>
      oldDelegate.diagramId != diagramId;
}
