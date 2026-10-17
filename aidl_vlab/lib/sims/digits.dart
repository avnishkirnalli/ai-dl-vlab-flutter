import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Shared digit utilities: stroke templates, rasterisation to 28×28 (MNIST-like)
/// and a tiny template-matching classifier used by the CNN & AutoEncoder labs.

typedef Stroke = List<Offset>;

List<Offset> _arc(double cx, double cy, double rx, double ry, double a0, double a1, [int n = 24]) => [
  for (var i = 0; i <= n; i++) Offset(cx + rx * math.cos(a0 + (a1 - a0) * i / n), cy + ry * math.sin(a0 + (a1 - a0) * i / n)),
];

List<Offset> _poly(List<double> xy) => [for (var i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1])];

/// Hand-crafted single-line digit shapes in a unit box (y grows downward).
final Map<int, List<Stroke>> digitTemplates = {
  0: [_arc(0.5, 0.5, 0.34, 0.5, 0, 2 * math.pi, 40)],
  1: [
    _poly([0.3, 0.2, 0.55, 0.0, 0.55, 1.0]),
  ],
  2: [
    [
      ..._arc(0.5, 0.28, 0.34, 0.28, math.pi * 1.05, math.pi * 2.25),
      ..._poly([0.15, 1.0, 0.9, 1.0]),
    ],
  ],
  3: [
    [..._arc(0.48, 0.25, 0.32, 0.25, -math.pi * 0.85, math.pi * 0.5), ..._arc(0.48, 0.74, 0.36, 0.26, -math.pi * 0.5, math.pi * 0.85)],
  ],
  4: [
    _poly([0.68, 1.0, 0.68, 0.0, 0.08, 0.68, 0.92, 0.68]),
  ],
  5: [
    [
      ..._poly([0.85, 0.0, 0.22, 0.0, 0.18, 0.44]),
      ..._arc(0.5, 0.68, 0.36, 0.32, -math.pi * 0.75, math.pi * 0.85),
    ],
  ],
  6: [
    [
      ..._poly([0.75, 0.0, 0.42, 0.18]),
      ..._arc(0.5, 0.7, 0.32, 0.3, math.pi * 1.05, math.pi * 3.05),
    ],
  ],
  7: [
    _poly([0.1, 0.0, 0.9, 0.0, 0.4, 1.0]),
  ],
  8: [
    [..._arc(0.5, 0.25, 0.26, 0.25, math.pi * 0.5, math.pi * 2.5), ..._arc(0.5, 0.73, 0.32, 0.27, -math.pi * 0.5, math.pi * 1.5)],
  ],
  9: [
    [
      ..._arc(0.48, 0.3, 0.3, 0.3, 0, 2 * math.pi),
      ..._poly([0.78, 0.3, 0.72, 1.0]),
    ],
  ],
};

/// Rasterises strokes into a [size]×[size] float image in [0,1], fitting the
/// drawing's bounding box into a centred box of [box] pixels (like MNIST's 20/28).
Float32List rasterize(List<Stroke> strokes, {int size = 28, double box = 20, double radius = 1.35}) {
  final img = Float32List(size * size);
  final all = strokes.expand((s) => s).toList();
  if (all.isEmpty) return img;
  var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
  for (final p in all) {
    minX = math.min(minX, p.dx);
    minY = math.min(minY, p.dy);
    maxX = math.max(maxX, p.dx);
    maxY = math.max(maxY, p.dy);
  }
  final span = math.max(math.max(maxX - minX, maxY - minY), 1e-3);
  final scale = box / span;
  final cx = (minX + maxX) / 2, cy = (minY + maxY) / 2;
  Offset map(Offset p) => Offset((p.dx - cx) * scale + size / 2, (p.dy - cy) * scale + size / 2);

  final segs = <(Offset, Offset)>[];
  for (final s in strokes) {
    if (s.length == 1) segs.add((map(s[0]), map(s[0])));
    for (var i = 1; i < s.length; i++) {
      segs.add((map(s[i - 1]), map(s[i])));
    }
  }
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = Offset(x + 0.5, y + 0.5);
      var best = double.infinity;
      for (final (a, b) in segs) {
        final d = _segDist(p, a, b);
        if (d < best) best = d;
      }
      img[y * size + x] = (1 - (best - radius) / 1.1).clamp(0.0, 1.0);
    }
  }
  return img;
}

double _segDist(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.distanceSquared;
  if (len2 == 0) return (p - a).distance;
  final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

Float32List blur(Float32List img, int size, {int passes = 2}) {
  var src = img;
  for (var k = 0; k < passes; k++) {
    final dst = Float32List(size * size);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        var s = 0.0, w = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final xx = x + dx, yy = y + dy;
            if (xx < 0 || yy < 0 || xx >= size || yy >= size) continue;
            final ww = (dx == 0 ? 2 : 1) * (dy == 0 ? 2 : 1).toDouble();
            s += src[yy * size + xx] * ww;
            w += ww;
          }
        }
        dst[y * size + x] = s / w;
      }
    }
    src = dst;
  }
  return src;
}

class DigitClassifier {
  late final List<Float32List> _templates;
  DigitClassifier() {
    _templates = [for (var d = 0; d < 10; d++) blur(rasterize(digitTemplates[d]!), 28)];
  }

  /// Returns softmax probabilities for digits 0–9.
  List<double> predict(Float32List img) {
    final b = blur(img, 28);
    final nb = math.sqrt(b.fold<double>(0, (s, v) => s + v * v));
    if (nb < 1e-6) return List.filled(10, 0.1);
    final scores = <double>[];
    for (final t in _templates) {
      var dot = 0.0, nt = 0.0;
      for (var i = 0; i < t.length; i++) {
        dot += t[i] * b[i];
        nt += t[i] * t[i];
      }
      scores.add(dot / (nb * math.sqrt(nt)));
    }
    final mx = scores.reduce(math.max);
    final ex = scores.map((s) => math.exp((s - mx) * 28)).toList();
    final sum = ex.reduce((a, b) => a + b);
    return ex.map((e) => e / sum).toList();
  }
}

/// Jittered copy of a template, used for "Sample" buttons.
List<Stroke> sampleDigit(int d, math.Random r) {
  final ang = (r.nextDouble() - 0.5) * 0.25;
  final sx = 0.85 + r.nextDouble() * 0.3;
  return [
    for (final s in digitTemplates[d]!)
      [
        for (final p in s)
          Offset(
            0.5 + ((p.dx - 0.5) * math.cos(ang) - (p.dy - 0.5) * math.sin(ang)) * sx * 0.62 + (r.nextDouble() - 0.5) * 0.006,
            0.5 + ((p.dx - 0.5) * math.sin(ang) + (p.dy - 0.5) * math.cos(ang)) * 0.72 + (r.nextDouble() - 0.5) * 0.006,
          ),
      ],
  ];
}

/// Paints a float image as cells using [ramp].
void paintGrayImage(Canvas canvas, Rect rect, Float32List img, int size, Color Function(double) ramp, {double gap = 0}) {
  final cw = rect.width / size, ch = rect.height / size;
  final p = Paint();
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      p.color = ramp(img[y * size + x]);
      canvas.drawRect(Rect.fromLTWH(rect.left + x * cw, rect.top + y * ch, cw - gap + 0.4, ch - gap + 0.4), p);
    }
  }
}
