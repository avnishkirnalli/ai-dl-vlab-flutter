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

  @override
  bool shouldRepaint(covariant _TheoryDiagramPainter oldDelegate) =>
      oldDelegate.diagramId != diagramId;
}
