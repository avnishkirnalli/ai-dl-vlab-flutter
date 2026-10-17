import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'digits.dart';
import 'field.dart';
import 'sim_kit.dart';

class _Kernel {
  final String name;
  final List<double> k;
  const _Kernel(this.name, this.k);
}

const _kernels = [
  _Kernel('Vertical edge', [1, 0, -1, 1, 0, -1, 1, 0, -1]),
  _Kernel('Horizontal edge', [1, 1, 1, 0, 0, 0, -1, -1, -1]),
  _Kernel('Diagonal ↘', [0, 1, 1, -1, 0, 1, -1, -1, 0]),
  _Kernel('Blob / blur', [1, 2, 1, 2, 4, 2, 1, 2, 1]),
];

Float32List _conv(Float32List img, List<double> k) {
  const n = 28, m = 26;
  final out = Float32List(m * m);
  final norm = k.map((v) => v.abs()).reduce((a, b) => a + b) / 2;
  for (var y = 0; y < m; y++) {
    for (var x = 0; x < m; x++) {
      var s = 0.0;
      for (var j = 0; j < 3; j++) {
        for (var i = 0; i < 3; i++) {
          s += img[(y + j) * n + x + i] * k[j * 3 + i];
        }
      }
      out[y * m + x] = math.max(0.0, s / norm).clamp(0.0, 1.0); // ReLU
    }
  }
  return out;
}

Float32List _pool(Float32List map) {
  const m = 26, p = 13;
  final out = Float32List(p * p);
  for (var y = 0; y < p; y++) {
    for (var x = 0; x < p; x++) {
      out[y * p + x] = [
        map[(2 * y) * m + 2 * x],
        map[(2 * y) * m + 2 * x + 1],
        map[(2 * y + 1) * m + 2 * x],
        map[(2 * y + 1) * m + 2 * x + 1],
      ].reduce(math.max);
    }
  }
  return out;
}

/// Samples live in a unit box; the pad is 1.25× wider than tall.
List<Stroke> _centered(List<Stroke> s) => [
  for (final st in s) [for (final p in st) p + const Offset(0.125, 0)],
];

class CnnSim extends StatefulWidget {
  const CnnSim({super.key});
  @override
  State<CnnSim> createState() => _CnnSimState();
}

class _CnnSimState extends State<CnnSim> with TickerProviderStateMixin, SimLoop {
  final _clf = DigitClassifier();
  final _rng = math.Random();
  final strokes = <Stroke>[];
  Float32List input = Float32List(28 * 28);
  List<Float32List> maps = List.generate(4, (_) => Float32List(26 * 26));
  List<Float32List> pooled = List.generate(4, (_) => Float32List(13 * 13));
  List<double> probs = List.filled(10, 0.1);
  int kernel = 0;
  double scan = 26 * 26.0; // scan position (index); full = done

  @override
  void tick(double dt) {
    scan += dt * 220;
    if (scan >= 26 * 26) {
      scan = 26 * 26.0;
      running = false;
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    strokes.addAll(_centered(sampleDigit(7, _rng)));
    _recompute();
  }

  void _recompute() {
    input = rasterize(strokes);
    maps = [for (final k in _kernels) _conv(input, k.k)];
    pooled = maps.map(_pool).toList();
    probs = strokes.isEmpty ? List.filled(10, 0.0) : _clf.predict(input);
  }

  @override
  Widget build(BuildContext context) {
    final best = probs.indexOf(probs.reduce(math.max));
    final ranked = List.generate(10, (i) => i)..sort((a, b) => probs[b].compareTo(probs[a]));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.25,
          caption: 'Draw a digit (0–9)',
          overlay: [
            if (strokes.isEmpty)
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.gesture_rounded, color: Colors.white24, size: 48),
                        SizedBox(height: 6),
                        Text('touch-friendly canvas', style: TextStyle(color: Colors.white38)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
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
                child: CustomPaint(size: size, painter: _InkPainter(strokes)),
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
                  ..addAll(_centered(sampleDigit(_rng.nextInt(10), _rng)));
                _recompute();
              }),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 12)),
                onPressed: () => setState(() {
                  scan = 0;
                  running = true;
                }),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Convolve'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _StageTitle('1', 'Input 28×28  ·  kernel slides over it'),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CustomPaint(painter: _ScanPainter(input, maps[kernel], scan)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_kernels[kernel].name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  _KernelGrid(_kernels[kernel].k),
                  const SizedBox(height: 8),
                  Text(
                    scan < 26 * 26
                        ? 'Position (${(scan ~/ 26)}, ${(scan.toInt() % 26)}) → output pixel'
                        : 'Multiply 3×3 window by kernel, sum, then ReLU.',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _StageTitle('2', 'Feature maps 26×26 (tap to pick a kernel)'),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    kernel = i;
                    scan = 0;
                    running = true;
                  }),
                  child: _MapTile(maps[i], 26, selected: kernel == i, label: _kernels[i].name.split(' ').first),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        _StageTitle('3', 'Max-pooled 13×13'),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: _MapTile(pooled[i], 13, selected: false))],
          ],
        ),
        const SizedBox(height: 16),
        _StageTitle('4', 'Dense + softmax → prediction'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Prediction: ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.right),
                  ),
                  Text(
                    strokes.isEmpty ? '—' : '$best',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.right),
                  ),
                  const SizedBox(width: 6),
                  if (strokes.isNotEmpty)
                    Text(
                      '(${(probs[best] * 100).round()}%)',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.right),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (final d in ranked.take(3))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        child: Text('$d', style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        child: AnimatedBarLite(
                          value: probs[d],
                          color: d == best ? AppColors.maroon : AppColors.maroonLight.withValues(alpha: 0.5),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          '${(probs[d] * 100).toStringAsFixed(0)}%',
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              SizedBox(
                height: 64,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var d = 0; d < 10; d++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              height: 4 + 40 * probs[d],
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: d == best ? AppColors.maroon : AppColors.line,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('$d', style: TextStyle(fontSize: 11, fontWeight: d == best ? FontWeight.w900 : FontWeight.w500)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const HintBanner(
          'Toy model: the dense layer here is a template matcher so it runs instantly offline. Real CNNs learn these weights with backprop.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    );
  }
}

class AnimatedBarLite extends StatelessWidget {
  final double value;
  final Color color;
  const AnimatedBarLite({super.key, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 12,
      decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(6)),
      alignment: Alignment.centerLeft,
      child: AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 250),
        widthFactor: value.clamp(0.02, 1.0),
        child: Container(
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );
  }
}

class _StageTitle extends StatelessWidget {
  final String n, text;
  const _StageTitle(this.n, this.text);
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.maroon, shape: BoxShape.circle),
          child: Text(
            n,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        ),
      ],
    );
  }
}

class _KernelGrid extends StatelessWidget {
  final List<double> k;
  const _KernelGrid(this.k);
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 3,
        crossAxisSpacing: 3,
        children: [
          for (final v in k)
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: v > 0
                    ? AppColors.classes[1].withValues(alpha: 0.2 + 0.15 * v.abs())
                    : v < 0
                    ? AppColors.classes[0].withValues(alpha: 0.2 + 0.15 * v.abs())
                    : AppColors.line,
              ),
              child: Text(v.toStringAsFixed(0), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

class _MapTile extends StatelessWidget {
  final Float32List img;
  final int size;
  final bool selected;
  final String? label;
  const _MapTile(this.img, this.size, {required this.selected, this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? AppColors.maroon : Colors.transparent, width: 2.4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _ImgPainter(img, size))),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 4),
          Text(label!, style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
        ],
      ],
    );
  }
}

class _ImgPainter extends CustomPainter {
  final Float32List img;
  final int n;
  _ImgPainter(this.img, this.n);
  @override
  void paint(Canvas canvas, Size size) => paintGrayImage(canvas, Offset.zero & size, img, n, (v) => magma(v * 0.95));
  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _InkPainter extends CustomPainter {
  final List<Stroke> strokes;
  _InkPainter(this.strokes);
  @override
  void paint(Canvas canvas, Size size) {
    paintGrid(canvas, size, divisions: 8);
    final s = size.height;
    for (final glow in [true, false]) {
      final p = Paint()
        ..color = glow ? const Color(0xFF8B7CFF).withValues(alpha: 0.35) : Colors.white
        ..strokeWidth = glow ? 30 : 18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (glow) p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      for (final st in strokes) {
        if (st.length == 1) {
          canvas.drawCircle(st[0] * s, p.strokeWidth / 2, p..style = PaintingStyle.fill);
          p.style = PaintingStyle.stroke;
          continue;
        }
        final path = Path()..moveTo(st[0].dx * s, st[0].dy * s);
        for (final q in st.skip(1)) {
          path.lineTo(q.dx * s, q.dy * s);
        }
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

/// Input image with the sliding 3×3 window, and the output map filling in.
class _ScanPainter extends CustomPainter {
  final Float32List input, map;
  final double scan;
  _ScanPainter(this.input, this.map, this.scan);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.simBg);
    final rect = Offset.zero & size;
    paintGrayImage(canvas, rect, input, 28, (v) => Color.lerp(const Color(0xFF151B30), Colors.white, v)!, gap: 0.6);
    final done = scan.floor();
    if (done < 26 * 26) {
      // Overlay partially-computed output in the interior
      final cw = size.width / 28;
      for (var i = 0; i < done; i++) {
        final y = i ~/ 26, x = i % 26;
        canvas.drawRect(Rect.fromLTWH((x + 1) * cw, (y + 1) * cw, cw, cw), Paint()..color = magma(map[i] * 0.95).withValues(alpha: 0.85));
      }
      final y = done ~/ 26, x = done % 26;
      final win = Rect.fromLTWH(x * cw, y * cw, cw * 3, cw * 3);
      canvas.drawRect(win, Paint()..color = const Color(0xFFFFC145).withValues(alpha: 0.25));
      canvas.drawRect(
        win,
        Paint()
          ..color = const Color(0xFFFFC145)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
