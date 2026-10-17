import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'digits.dart';
import 'sim_kit.dart';

/// Linear autoencoder stand-in: encoder = 2-D DCT keeping the K lowest
/// frequencies (zig-zag order); decoder = inverse DCT. This is the same family
/// of solution a linear AE with MSE converges to (a low-dim linear subspace).
class _Codec {
  static const n = 28;
  late final List<List<double>> c; // DCT basis matrix [k][x]
  late final List<(int, int)> zigzag;
  _Codec() {
    c = List.generate(
      n,
      (k) => List.generate(n, (x) {
        final a = k == 0 ? math.sqrt(1 / n) : math.sqrt(2 / n);
        return a * math.cos(math.pi * (2 * x + 1) * k / (2 * n));
      }),
    );
    zigzag =
        [
          for (var u = 0; u < n; u++)
            for (var v = 0; v < n; v++) (u, v),
        ]..sort((a, b) {
          final s = (a.$1 + a.$2).compareTo(b.$1 + b.$2);
          return s != 0 ? s : a.$1.compareTo(b.$1);
        });
  }

  List<double> encode(Float32List img, int k) {
    // coef = C · img · Cᵀ
    final tmp = List.generate(n, (_) => List.filled(n, 0.0));
    for (var u = 0; u < n; u++) {
      for (var x = 0; x < n; x++) {
        var s = 0.0;
        for (var y = 0; y < n; y++) {
          s += c[u][y] * img[y * n + x];
        }
        tmp[u][x] = s;
      }
    }
    final coef = <double>[];
    for (final (u, v) in zigzag.take(k)) {
      var s = 0.0;
      for (var x = 0; x < n; x++) {
        s += tmp[u][x] * c[v][x];
      }
      coef.add(s);
    }
    return coef;
  }

  Float32List decode(List<double> coef) {
    final out = Float32List(n * n);
    for (var i = 0; i < coef.length; i++) {
      final (u, v) = zigzag[i];
      final a = coef[i];
      if (a.abs() < 1e-9) continue;
      for (var y = 0; y < n; y++) {
        final cy = c[u][y] * a;
        for (var x = 0; x < n; x++) {
          out[y * n + x] += cy * c[v][x];
        }
      }
    }
    for (var i = 0; i < out.length; i++) {
      out[i] = out[i].clamp(0.0, 1.0);
    }
    return out;
  }
}

class AutoencoderSim extends StatefulWidget {
  const AutoencoderSim({super.key});
  @override
  State<AutoencoderSim> createState() => _AutoencoderSimState();
}

class _AutoencoderSimState extends State<AutoencoderSim> with TickerProviderStateMixin, SimLoop {
  final _codec = _Codec();
  final _rng = math.Random(9);
  static const sizes = [2, 4, 8, 16, 32, 64, 128, 256];
  int sizeIdx = 3;
  bool noise = false;
  final strokes = <Stroke>[];
  Float32List clean = Float32List(784), input = Float32List(784), recon = Float32List(784);
  List<double> latent = [];
  double flow = 0;

  int get k => sizes[sizeIdx];

  @override
  bool get alwaysAnimate => true;

  @override
  void tick(double dt) => setState(() => flow = (flow + dt * 0.6) % 1);

  @override
  void initState() {
    super.initState();
    strokes.addAll(_shift(sampleDigit(3, _rng)));
    _recompute();
  }

  List<Stroke> _shift(List<Stroke> s) => [
    for (final st in s) [for (final p in st) p + const Offset(0.3, 0)],
  ];

  void _recompute() {
    clean = rasterize(strokes);
    input = Float32List.fromList(clean);
    if (noise) {
      final r = math.Random(42);
      for (var i = 0; i < input.length; i++) {
        input[i] = (input[i] + (r.nextDouble() - 0.5) * 0.9 + (r.nextDouble() < 0.06 ? 0.8 : 0)).clamp(0.0, 1.0);
      }
    }
    latent = _codec.encode(input, k);
    recon = _codec.decode(latent);
  }

  double get mse {
    var s = 0.0;
    for (var i = 0; i < 784; i++) {
      s += math.pow(recon[i] - clean[i], 2);
    }
    return s / 784;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.6,
          caption: 'Draw here',
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              Offset norm(Offset p) => Offset(p.dx / size.height, p.dy / size.height);
              return SimTouch(
                onDown: (p) => setState(() => strokes.add([norm(p)])),
                onMove: (p) => setState(() {
                  strokes.last.add(norm(p));
                  _recompute();
                }),
                onUp: () => setState(_recompute),
                child: CustomPaint(size: size, painter: _Ink(strokes)),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SimButton(
              icon: Icons.delete_outline_rounded,
              label: 'Clear',
              onTap: () => setState(() {
                strokes.clear();
                _recompute();
              }),
            ),
            const SizedBox(width: 8),
            SimButton(
              icon: Icons.auto_awesome_rounded,
              label: 'Sample',
              onTap: () => setState(() {
                strokes
                  ..clear()
                  ..addAll(_shift(sampleDigit(_rng.nextInt(10), _rng)));
                _recompute();
              }),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SimPanel(aspectRatio: 2.1, child: CustomPaint(painter: _HourglassPainter(input, recon, latent, flow, k))),
        const SizedBox(height: 12),
        SimSlider(
          label: 'Latent size',
          value: sizeIdx.toDouble(),
          min: 0,
          max: sizes.length - 1.0,
          divisions: sizes.length - 1,
          format: (_) => '$k',
          onChanged: (v) => setState(() {
            sizeIdx = v.round();
            _recompute();
          }),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: noise,
          activeTrackColor: AppColors.maroon,
          title: const Text('Add noise to input (denoising)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
          subtitle: const Text('Error is measured against the clean image', style: TextStyle(fontSize: 12.5)),
          onChanged: (v) => setState(() {
            noise = v;
            _recompute();
          }),
        ),
        MetricRow([
          Metric('Compression', '${(784 / k).toStringAsFixed(k > 100 ? 1 : 0)}×'),
          Metric('Recon. MSE', mse.toStringAsFixed(4), color: AppColors.wrong),
          Metric('Quality', '${((1 - math.min(1, mse * 12)) * 100).round()}%', color: AppColors.right),
        ]),
      ],
    );
  }
}

class _Ink extends CustomPainter {
  final List<Stroke> strokes;
  _Ink(this.strokes);
  @override
  void paint(Canvas canvas, Size size) {
    paintGrid(canvas, size, divisions: 8);
    final s = size.height;
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final st in strokes) {
      final path = Path()..moveTo(st[0].dx * s, st[0].dy * s);
      for (final q in st) {
        path.lineTo(q.dx * s, q.dy * s);
      }
      if (st.length == 1) path.lineTo(st[0].dx * s + 0.1, st[0].dy * s);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _HourglassPainter extends CustomPainter {
  final Float32List input, recon;
  final List<double> latent;
  final double flow;
  final int k;
  _HourglassPainter(this.input, this.recon, this.latent, this.flow, this.k);

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height, w = size.width;
    final tile = h * 0.62;
    final top = (h - tile) / 2 + 6;
    final inRect = Rect.fromLTWH(w * 0.03, top, tile, tile);
    final outRect = Rect.fromLTWH(w * 0.97 - tile, top, tile, tile);
    final midX = w / 2;
    final latH = (h * 0.12 + h * 0.6 * (math.log(k) / math.log(256))).clamp(10.0, h * 0.72);
    final latRect = Rect.fromCenter(center: Offset(midX, top + tile / 2), width: 18, height: latH);

    // encoder / decoder trapezoids
    Path trap(Rect a, Rect b) => Path()
      ..moveTo(a.left, a.top)
      ..lineTo(b.left, b.top)
      ..lineTo(b.left, b.bottom)
      ..lineTo(a.left, a.bottom)
      ..close();
    final encA = Rect.fromLTRB(inRect.right + 8, inRect.top, inRect.right + 8, inRect.bottom);
    final encB = Rect.fromLTRB(latRect.left - 6, latRect.top, latRect.left - 6, latRect.bottom);
    final decA = Rect.fromLTRB(latRect.right + 6, latRect.top, latRect.right + 6, latRect.bottom);
    final decB = Rect.fromLTRB(outRect.left - 8, outRect.top, outRect.left - 8, outRect.bottom);
    final grad = Paint()
      ..shader = const LinearGradient(colors: [Color(0x557986CB), Color(0x22FFFFFF)])
          .createShader(Rect.fromLTRB(encA.left, 0, encB.left, 1));
    canvas.drawPath(trap(encA, encB), grad);
    canvas.drawPath(
      trap(decA, decB),
      Paint()
        ..shader = const LinearGradient(colors: [Color(0x22FFFFFF), Color(0x5564B5F6)])
            .createShader(Rect.fromLTRB(decA.left, 0, decB.left, 1)),
    );

    // flowing particles
    final r = math.Random(3);
    for (var i = 0; i < 26; i++) {
      final phase = (flow + i / 26) % 1;
      final lane = r.nextDouble() * 2 - 1;
      Offset at(double t) {
        if (t < 0.5) {
          final u = t / 0.5;
          final x = encA.left + (encB.left - encA.left) * u;
          final half = (inRect.height / 2) * (1 - u) + (latH / 2) * u;
          return Offset(x, inRect.center.dy + lane * half * 0.9);
        }
        final u = (t - 0.5) / 0.5;
        final x = decA.left + (decB.left - decA.left) * u;
        final half = (latH / 2) * (1 - u) + (outRect.height / 2) * u;
        return Offset(x, outRect.center.dy + lane * half * 0.9);
      }

      final p = at(phase);
      canvas.drawCircle(p, 2.2, Paint()..color = Colors.white.withValues(alpha: 0.65 * math.sin(phase * math.pi)));
    }

    // latent bars
    canvas.drawRRect(RRect.fromRectAndRadius(latRect.inflate(4), const Radius.circular(8)), Paint()..color = const Color(0xFF242C4F));
    final shown = math.min(latent.length, 32);
    final maxA = latent.isEmpty ? 1.0 : latent.take(shown).map((e) => e.abs()).reduce(math.max).clamp(1e-6, double.infinity);
    final bh = latRect.height / shown;
    for (var i = 0; i < shown; i++) {
      final v = latent[i] / maxA;
      final len = 8 * v.abs() + 1;
      final y = latRect.top + i * bh;
      canvas.drawRect(
        Rect.fromLTWH(midX - len / 2 - 1, y + bh * 0.15, len + 2, math.max(1, bh * 0.7)),
        Paint()..color = (v >= 0 ? AppColors.classes[1] : AppColors.classes[0]),
      );
    }
    paintLabel(canvas, 'z ($k)', Offset(midX, latRect.top - 14), center: true, color: Colors.white, size: 11, weight: FontWeight.w800);

    void img(Rect rr, Float32List im) {
      canvas.drawRRect(RRect.fromRectAndRadius(rr.inflate(3), const Radius.circular(8)), Paint()..color = Colors.white24);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(rr, const Radius.circular(6)));
      paintGrayImage(canvas, rr, im, 28, (v) => Color.lerp(const Color(0xFF0B0F1E), Colors.white, v)!);
      canvas.restore();
    }

    img(inRect, input);
    img(outRect, recon);
    paintLabel(canvas, 'Input x', Offset(inRect.center.dx, 14), center: true, color: Colors.white70);
    paintLabel(canvas, 'Encoder', Offset((encA.left + encB.left) / 2, h - 12), center: true, color: Colors.white38, size: 10);
    paintLabel(canvas, 'Decoder', Offset((decA.left + decB.left) / 2, h - 12), center: true, color: Colors.white38, size: 10);
    paintLabel(canvas, 'Output x̂', Offset(outRect.center.dx, 14), center: true, color: Colors.white70);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
