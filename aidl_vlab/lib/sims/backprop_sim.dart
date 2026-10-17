import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'sim_kit.dart';

/// A real 2 → H → 1 MLP (tanh hidden, sigmoid output) trained on XOR.
class _Mlp {
  final int h;
  late List<List<double>> w1; // [h][2]
  late List<double> b1, w2;
  double b2 = 0;
  _Mlp(this.h, math.Random r) {
    double rnd() => (r.nextDouble() * 2 - 1) * 1.2;
    w1 = List.generate(h, (_) => [rnd(), rnd()]);
    b1 = List.generate(h, (_) => rnd() * 0.5);
    w2 = List.generate(h, (_) => rnd());
  }

  (List<double>, double) forward(double x, double y) {
    final hs = [for (var j = 0; j < h; j++) _tanh(w1[j][0] * x + w1[j][1] * y + b1[j])];
    var z = b2;
    for (var j = 0; j < h; j++) {
      z += w2[j] * hs[j];
    }
    return (hs, sigmoid(z));
  }

  static double _tanh(double v) {
    final e = math.exp(2 * v);
    return (e - 1) / (e + 1);
  }

  /// One full-batch gradient step; returns loss and fills [gradMag] (per-edge |grad|).
  double train(List<(double, double, int)> data, double lr, List<double> gradMag) {
    final gw1 = List.generate(h, (_) => [0.0, 0.0]);
    final gb1 = List.filled(h, 0.0), gw2 = List.filled(h, 0.0);
    var gb2 = 0.0, loss = 0.0;
    for (final (x, y, t) in data) {
      final (hs, o) = forward(x, y);
      final oc = o.clamp(1e-7, 1 - 1e-7);
      loss += -(t * math.log(oc) + (1 - t) * math.log(1 - oc));
      final dz = o - t; // dL/dz for sigmoid + BCE
      gb2 += dz;
      for (var j = 0; j < h; j++) {
        gw2[j] += dz * hs[j];
        final dh = dz * w2[j] * (1 - hs[j] * hs[j]);
        gw1[j][0] += dh * x;
        gw1[j][1] += dh * y;
        gb1[j] += dh;
      }
    }
    final n = data.length.toDouble();
    for (var j = 0; j < h; j++) {
      w2[j] -= lr * gw2[j] / n;
      w1[j][0] -= lr * gw1[j][0] / n;
      w1[j][1] -= lr * gw1[j][1] / n;
      b1[j] -= lr * gb1[j] / n;
    }
    b2 -= lr * gb2 / n;
    gradMag
      ..clear()
      ..addAll([
        for (var j = 0; j < h; j++) ...[gw1[j][0].abs() / n, gw1[j][1].abs() / n],
      ])
      ..addAll([for (var j = 0; j < h; j++) gw2[j].abs() / n]);
    return loss / n;
  }
}

class BackpropSim extends StatefulWidget {
  const BackpropSim({super.key});
  @override
  State<BackpropSim> createState() => _BackpropSimState();
}

class _BackpropSimState extends State<BackpropSim> with TickerProviderStateMixin, SimLoop {
  var _rng = math.Random(1);
  late _Mlp net;
  int hidden = 4;
  double lr = 0.8;
  int epoch = 0;
  final loss = <double>[];
  final grads = <double>[];
  double phase = 0; // 0..1 forward, 1..2 backward
  int sample = 0;
  double _acc = 0;

  static const data = [(-1.0, -1.0, 0), (-1.0, 1.0, 1), (1.0, -1.0, 1), (1.0, 1.0, 0)];

  @override
  bool get alwaysAnimate => true;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _rng = math.Random(DateTime.now().millisecondsSinceEpoch);
    net = _Mlp(hidden, _rng);
    epoch = 0;
    loss.clear();
    grads.clear();
  }

  @override
  void tick(double dt) {
    phase += dt * (running ? 1.1 : 0.45);
    if (phase >= 2) {
      phase -= 2;
      sample = (sample + 1) % 4;
    }
    if (running) {
      _acc += dt;
      while (_acc > 1 / 90) {
        _acc -= 1 / 90;
        final l = net.train(data, lr, grads);
        epoch++;
        if (epoch % 3 == 0) {
          loss.add(l);
          if (loss.length > 200) loss.removeAt(0);
        }
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final (sx, sy, st) = data[sample];
    final (hs, out) = net.forward(sx, sy);
    final correct = data.where((d) => (net.forward(d.$1, d.$2).$2 >= 0.5 ? 1 : 0) == d.$3).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.35,
          caption: phase < 1 ? 'Forward pass →' : '← Backward pass (gradients)',
          overlay: [
            Positioned(
              right: 12,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  'x = (${sx.toInt()}, ${sy.toInt()})  target $st',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          child: CustomPaint(painter: _NetPainter(net, hs, out, sx, sy, phase, grads)),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SimPanel(
                aspectRatio: 1,
                caption: 'Decision map',
                child: CustomPaint(painter: _MapPainter(net)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  for (final d in data) _XorRow(d.$1, d.$2, d.$3, net.forward(d.$1, d.$2).$2),
                  const SizedBox(height: 6),
                  Text(
                    '$correct / 4 correct',
                    style: TextStyle(fontWeight: FontWeight.w800, color: correct == 4 ? AppColors.right : AppColors.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SimControls(
          running: running,
          onPlay: toggleRun,
          onStep: () => setState(() {
            loss.add(net.train(data, lr, grads));
            epoch++;
          }),
          onReset: () => setState(() {
            running = false;
            _reset();
          }),
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Learning rate',
          value: lr,
          min: 0.05,
          max: 3,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) => setState(() => lr = v),
        ),
        SimSlider(
          label: 'Hidden units',
          value: hidden.toDouble(),
          min: 2,
          max: 6,
          divisions: 4,
          format: (v) => v.round().toString(),
          onChanged: (v) => setState(() {
            hidden = v.round();
            _reset();
          }),
        ),
        MetricRow([
          Metric('Epoch', '$epoch', color: AppColors.ink),
          Metric('Loss', loss.isEmpty ? '—' : loss.last.toStringAsFixed(4)),
          Metric('ŷ (current)', out.toStringAsFixed(2), color: AppColors.tip),
        ]),
        const SizedBox(height: 10),
        Sparkline(values: loss, label: 'Binary cross-entropy'),
      ],
    );
  }
}

class _XorRow extends StatelessWidget {
  final double x, y, p;
  final int t;
  const _XorRow(this.x, this.y, this.t, this.p);
  @override
  Widget build(BuildContext context) {
    final ok = (p >= 0.5 ? 1 : 0) == t;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: ok ? AppColors.rightBg : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ok ? AppColors.right.withValues(alpha: 0.4) : AppColors.line),
      ),
      child: Row(
        children: [
          Text('${x > 0 ? 1 : 0} ⊕ ${y > 0 ? 1 : 0} = $t', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const Spacer(),
          Text(
            p.toStringAsFixed(2),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: ok ? AppColors.right : AppColors.wrong,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _NetPainter extends CustomPainter {
  final _Mlp net;
  final List<double> hs;
  final double out, x, y, phase;
  final List<double> grads;
  _NetPainter(this.net, this.hs, this.out, this.x, this.y, this.phase, this.grads);

  @override
  void paint(Canvas canvas, Size size) {
    final h = net.h;
    final colX = [size.width * 0.14, size.width * 0.5, size.width * 0.86];
    Offset nodeY(int col, int i, int n) => Offset(colX[col], size.height * (0.18 + 0.7 * (n == 1 ? 0.5 : i / (n - 1))));
    final inputs = [nodeY(0, 0, 2), nodeY(0, 1, 2)];
    final hidden = [for (var j = 0; j < h; j++) nodeY(1, j, h)];
    final output = nodeY(2, 0, 1);
    final maxG = grads.isEmpty ? 1.0 : grads.reduce(math.max).clamp(1e-6, double.infinity);

    void edge(Offset a, Offset b, double w, double g, double t, bool backward) {
      final pos = w >= 0;
      final base = pos ? const Color(0xFF3DD6D0) : const Color(0xFFFF5D73);
      final thick = (w.abs() * 1.6).clamp(0.6, 6.0);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = base.withValues(alpha: 0.18 + (w.abs() / 3).clamp(0.0, 0.5))
          ..strokeWidth = thick
          ..strokeCap = StrokeCap.round,
      );
      // travelling pulse
      if (t >= 0 && t <= 1) {
        final p = backward ? Offset.lerp(b, a, t)! : Offset.lerp(a, b, t)!;
        final color = backward ? const Color(0xFFFFA24C) : const Color(0xFF7FB2FF);
        final r = backward ? 2.5 + 4 * (g / maxG) : 3.5;
        canvas.drawCircle(p, r * 2.4, Paint()..color = color.withValues(alpha: 0.25));
        canvas.drawCircle(p, r, Paint()..color = color);
      }
    }

    // Forward: layer 1 edges during phase 0..0.5, layer 2 during 0.5..1.
    // Backward: layer 2 edges during 1..1.5, layer 1 during 1.5..2.
    final f1 = phase < 0.5 ? phase / 0.5 : -1.0;
    final f2 = phase >= 0.5 && phase < 1 ? (phase - 0.5) / 0.5 : -1.0;
    final b2 = phase >= 1 && phase < 1.5 ? (phase - 1) / 0.5 : -1.0;
    final b1 = phase >= 1.5 ? (phase - 1.5) / 0.5 : -1.0;
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < 2; i++) {
        final g = grads.length > j * 2 + i ? grads[j * 2 + i] : 0.0;
        edge(inputs[i], hidden[j], net.w1[j][i], g, f1 >= 0 ? f1 : b1, f1 < 0);
      }
    }
    for (var j = 0; j < h; j++) {
      final g = grads.length > 2 * h + j ? grads[2 * h + j] : 0.0;
      edge(hidden[j], output, net.w2[j], g, f2 >= 0 ? f2 : b2, f2 < 0);
    }

    void node(Offset c, double act, String label, {double r = 17, bool lit = true}) {
      // act in [-1,1]
      final col = act >= 0 ? const Color(0xFF3DD6D0) : const Color(0xFFFF5D73);
      final glow = act.abs();
      canvas.drawCircle(c, r + 8, Paint()..color = col.withValues(alpha: 0.12 + 0.25 * glow * (lit ? 1 : 0.3)));
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFF1A2140));
      canvas.drawCircle(c, r, Paint()..color = col.withValues(alpha: (0.15 + 0.85 * glow) * (lit ? 1 : 0.4)));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      paintLabel(canvas, label, c, center: true, color: Colors.white, size: 11, weight: FontWeight.w800);
    }

    final litHidden = phase >= 0.5 || phase >= 1;
    final litOut = phase >= 1;
    node(inputs[0], x, 'x₁');
    node(inputs[1], y, 'x₂');
    for (var j = 0; j < h; j++) {
      node(hidden[j], hs[j], hs[j].toStringAsFixed(1), r: 15, lit: litHidden);
    }
    node(output, out * 2 - 1, out.toStringAsFixed(2), r: 21, lit: litOut);
    paintLabel(canvas, 'Input', Offset(colX[0], size.height - 12), center: true, color: Colors.white38);
    paintLabel(canvas, 'Hidden (tanh)', Offset(colX[1], size.height - 12), center: true, color: Colors.white38);
    paintLabel(canvas, 'Output σ', Offset(colX[2], size.height - 12), center: true, color: Colors.white38);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _MapPainter extends CustomPainter {
  final _Mlp net;
  _MapPainter(this.net);
  @override
  void paint(Canvas canvas, Size size) {
    paintField(canvas, size, 28, (x, y) {
      final p = net.forward(x * 2.8 - 1.4, y * 2.8 - 1.4).$2;
      return classBlend(AppColors.classes[0], AppColors.classes[1], p, strength: 0.75);
    });
    for (final (x, y, t) in _BackpropSimState.data) {
      final o = Offset((x + 1.4) / 2.8 * size.width, (1 - (y + 1.4) / 2.8) * size.height);
      paintGlowDot(canvas, o, AppColors.classes[t], r: 7);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
