import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'sim_kit.dart';

const _lines = ['Deep Learning Lab', 'Exp 8: OCR demo', 'Pixels become text', 'SPIT Mumbai 2026'];
const _confusions = {
  'e': 'c',
  'l': '1',
  'o': '0',
  'O': '0',
  'i': 'l',
  'a': 'o',
  'B': '8',
  'S': '5',
  'n': 'm',
  'r': 'n',
  't': 'f',
  'm': 'rn',
  'x': 'k',
  '2': 'z',
};

class _Char {
  final String ch;
  final Rect box; // image px
  final int line;
  double conf = 1;
  _Char(this.ch, this.box, this.line);
}

class OcrSim extends StatefulWidget {
  const OcrSim({super.key});
  @override
  State<OcrSim> createState() => _OcrSimState();
}

class _OcrSimState extends State<OcrSim> with TickerProviderStateMixin, SimLoop {
  static const w = 360, h = 230;
  Float32List? _ink; // 1 = ink, clean render
  final chars = <_Char>[];
  ui.Image? photo, gray, binary;
  double noise = 0.15;
  double threshold = 0.5;
  bool shadow = true;
  double progress = 1.2; // 0..1.2 scan animation; >1 = done
  int view = 3; // 0 photo 1 gray 2 binary 3 result
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _renderInk();
  }

  @override
  void dispose() {
    photo?.dispose();
    gray?.dispose();
    binary?.dispose();
    super.dispose();
  }

  Future<void> _renderInk() async {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawRect(const Rect.fromLTWH(0, 0, w + 0.0, h + 0.0), Paint()..color = Colors.white);
    var y = 26.0;
    for (var li = 0; li < _lines.length; li++) {
      final tp = TextPainter(
        text: TextSpan(
          text: _lines[li],
          style: TextStyle(color: Colors.black, fontSize: li == 0 ? 30 : 25, fontWeight: li == 0 ? FontWeight.w800 : FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      const x = 22.0;
      tp.paint(c, Offset(x, y));
      for (var i = 0; i < _lines[li].length; i++) {
        if (_lines[li][i] == ' ') continue;
        final boxes = tp.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
        if (boxes.isEmpty) continue;
        final b = boxes.first.toRect().shift(Offset(x, y));
        chars.add(_Char(_lines[li][i], Rect.fromLTRB(b.left, b.top + b.height * 0.12, b.right, b.bottom - b.height * 0.08), li));
      }
      y += tp.height + 14;
    }
    final img = await rec.endRecording().toImage(w, h);
    final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    if (bd == null || !mounted) return;
    final ink = Float32List(w * h);
    for (var i = 0; i < w * h; i++) {
      ink[i] = 1 - bd.getUint8(i * 4) / 255;
    }
    _ink = ink;
    _process();
  }

  Future<ui.Image> _toImage(Uint8List rgba) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
    return c.future;
  }

  Future<void> _process() async {
    final ink = _ink;
    if (ink == null) return;
    final gen = ++_gen;
    final r = math.Random(17);
    final g = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        // paper brightness with a shadow from the bottom-right corner
        final light = shadow ? 0.97 - 0.5 * math.pow(math.max(0, (x / w + y / h - 0.9) / 1.1), 1.4) : 0.95;
        var v = light * (1 - ink[i]) + 0.12 * ink[i];
        v += (r.nextDouble() - 0.5) * noise * 0.9;
        if (r.nextDouble() < noise * 0.04) v = r.nextDouble() * 0.3;
        g[i] = v.clamp(0.0, 1.0);
      }
    }
    final pRgba = Uint8List(w * h * 4), gRgba = Uint8List(w * h * 4), bRgba = Uint8List(w * h * 4);
    final bin = Uint8List(w * h);
    for (var i = 0; i < w * h; i++) {
      final v = g[i];
      pRgba[i * 4] = (v * 255).round();
      pRgba[i * 4 + 1] = (v * 240).round();
      pRgba[i * 4 + 2] = (v * 215).round();
      pRgba[i * 4 + 3] = 255;
      final gv = (v * 255).round();
      gRgba[i * 4] = gRgba[i * 4 + 1] = gRgba[i * 4 + 2] = gv;
      gRgba[i * 4 + 3] = 255;
      final b = v < threshold ? 1 : 0;
      bin[i] = b;
      final bv = b == 1 ? 15 : 255;
      bRgba[i * 4] = bRgba[i * 4 + 1] = bRgba[i * 4 + 2] = bv;
      bRgba[i * 4 + 3] = 255;
    }
    // per-character confidence = agreement of binarised pixels with clean glyph
    for (final c in chars) {
      var clean = 0, extra = 0, missing = 0;
      for (var y = c.box.top.floor(); y < c.box.bottom.ceil(); y++) {
        for (var x = c.box.left.floor(); x < c.box.right.ceil(); x++) {
          if (x < 0 || y < 0 || x >= w || y >= h) continue;
          final i = y * w + x;
          final isInk = ink[i] > 0.5;
          if (isInk) clean++;
          if (isInk && bin[i] == 0) missing++;
          if (!isInk && bin[i] == 1) extra++;
        }
      }
      c.conf = (1 - (extra + missing) / math.max(clean, 1) * 0.8).clamp(0.0, 1.0);
    }
    final imgs = await Future.wait([_toImage(pRgba), _toImage(gRgba), _toImage(bRgba)]);
    if (!mounted || gen != _gen) {
      for (final i in imgs) {
        i.dispose();
      }
      return;
    }
    setState(() {
      photo?.dispose();
      gray?.dispose();
      binary?.dispose();
      photo = imgs[0];
      gray = imgs[1];
      binary = imgs[2];
    });
  }

  @override
  void tick(double dt) {
    setState(() {
      progress += dt * 0.28;
      view = progress < 0.12
          ? 0
          : progress < 0.24
          ? 1
          : progress < 0.36
          ? 2
          : 3;
      if (progress >= 1.2) running = false;
    });
  }

  String _read(_Char c) => c.conf < 0.5 ? (_confusions[c.ch] ?? '?') : c.ch;

  @override
  Widget build(BuildContext context) {
    final scanY = progress < 0.36 ? -1.0 : ((progress - 0.36) / 0.6).clamp(0.0, 1.0) * h;
    final done = progress >= 0.96;
    final visible = chars.where((c) => done || c.box.center.dy < scanY).toList();
    final avg = visible.isEmpty ? 0.0 : visible.fold<double>(0, (s, c) => s + c.conf) / visible.length;
    final errors = visible.where((c) => c.conf < 0.5).length;
    final images = [photo, gray, binary, binary];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: w / h,
          child: CustomPaint(painter: _DocPainter(images[view], chars, visible.toSet(), scanY, view)),
        ),
        const SizedBox(height: 10),
        SegmentPicker<int>(
          items: const [(0, 'Photo', null), (1, 'Grayscale', null), (2, 'Threshold', null), (3, 'Boxes', null)],
          value: view,
          onChanged: (v) => setState(() {
            view = v;
            running = false;
            progress = 1.2;
          }),
        ),
        const SizedBox(height: 10),
        SimControls(
          running: running,
          playLabel: 'Scan',
          onPlay: () => setState(() {
            if (!running) progress = 0;
            running = !running;
          }),
          onReset: () => setState(() {
            running = false;
            progress = 0;
            view = 0;
          }),
          extra: [
            FilterChip(
              selected: shadow,
              onSelected: (v) {
                setState(() => shadow = v);
                _process();
              },
              label: const Text('Shadow'),
              selectedColor: AppColors.blush,
              checkmarkColor: AppColors.maroon,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Noise',
          value: noise,
          min: 0,
          max: 0.8,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) {
            setState(() => noise = v);
            _process();
          },
        ),
        SimSlider(
          label: 'Threshold T',
          value: threshold,
          min: 0.1,
          max: 0.9,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) {
            setState(() => threshold = v);
            _process();
          },
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.text_snippet_outlined, size: 18, color: AppColors.maroon),
                  SizedBox(width: 6),
                  Text('Recognised text', style: TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 8),
              for (var li = 0; li < _lines.length; li++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text.rich(
                    TextSpan(children: _lineSpans(li, visible.toSet())),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 15, height: 1.4),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        MetricRow([
          Metric('Characters', '${visible.length}/${chars.length}', color: AppColors.ink),
          Metric('Avg confidence', visible.isEmpty ? '—' : '${(avg * 100).round()}%', color: AppColors.right),
          Metric('Misreads', '$errors', color: AppColors.wrong),
        ]),
      ],
    );
  }

  List<InlineSpan> _lineSpans(int li, Set<_Char> visible) {
    final spans = <InlineSpan>[];
    final lineChars = chars.where((c) => c.line == li).toList();
    var ci = 0;
    for (var i = 0; i < _lines[li].length; i++) {
      if (_lines[li][i] == ' ') {
        spans.add(const TextSpan(text: ' '));
        continue;
      }
      if (ci >= lineChars.length) break;
      final c = lineChars[ci++];
      if (!visible.contains(c)) {
        spans.add(
          const TextSpan(
            text: '·',
            style: TextStyle(color: AppColors.line),
          ),
        );
        continue;
      }
      final bad = c.conf < 0.5, meh = c.conf < 0.75;
      spans.add(
        TextSpan(
          text: _read(c),
          style: TextStyle(
            color: bad
                ? AppColors.wrong
                : meh
                ? AppColors.gold
                : AppColors.ink,
            backgroundColor: bad ? AppColors.wrongBg : null,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return spans;
  }
}

class _DocPainter extends CustomPainter {
  final ui.Image? img;
  final List<_Char> chars;
  final Set<_Char> visible;
  final double scanY;
  final int view;
  _DocPainter(this.img, this.chars, this.visible, this.scanY, this.view);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / _OcrSimState.w, sy = size.height / _OcrSimState.h;
    if (img != null) {
      paintImage(canvas: canvas, rect: Offset.zero & size, image: img!, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
    }
    if (view == 3) {
      for (final c in visible) {
        final r = Rect.fromLTRB(c.box.left * sx, c.box.top * sy, c.box.right * sx, c.box.bottom * sy);
        final col = c.conf < 0.5
            ? AppColors.wrong
            : c.conf < 0.75
            ? AppColors.gold
            : AppColors.right;
        canvas.drawRect(r, Paint()..color = col.withValues(alpha: 0.12));
        canvas.drawRect(
          r,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
      }
    }
    if (scanY >= 0 && scanY < _OcrSimState.h) {
      final y = scanY * sy;
      canvas.drawRect(
        Rect.fromLTWH(0, y - 26, size.width, 26),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.tip.withValues(alpha: 0), AppColors.tip.withValues(alpha: 0.3)],
          ).createShader(Rect.fromLTWH(0, y - 26, 1, 26)),
      );
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = const Color(0xFF64B5F6)
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
