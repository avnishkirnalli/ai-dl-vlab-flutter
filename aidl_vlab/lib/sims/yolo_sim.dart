import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'sim_kit.dart';

class _Obj {
  final String cls;
  final Color color;
  Rect box; // normalised 0..1
  _Obj(this.cls, this.color, this.box);
}

class _Det {
  final int obj; // -1 = false positive
  final String cls;
  final Color color;
  final Rect box;
  final double conf;
  bool suppressed = false;
  _Det(this.obj, this.cls, this.color, this.box, this.conf);
}

double iou(Rect a, Rect b) {
  final i = a.intersect(b);
  if (i.width <= 0 || i.height <= 0) return 0;
  final inter = i.width * i.height;
  return inter / (a.width * a.height + b.width * b.height - inter);
}

class YoloSim extends StatefulWidget {
  const YoloSim({super.key});
  @override
  State<YoloSim> createState() => _YoloSimState();
}

class _YoloSimState extends State<YoloSim> with TickerProviderStateMixin, SimLoop {
  double time = 0;
  double stage = 0; // 0 idle … 4 done (animated)
  double confThr = 0.35;
  double iouThr = 0.45;
  bool nms = true;
  int grid = 7;
  int? selectedCell;

  late final List<_Obj> objs = [
    _Obj('car', AppColors.classes[2], const Rect.fromLTWH(0.08, 0.56, 0.36, 0.22)),
    _Obj('person', AppColors.classes[0], const Rect.fromLTWH(0.6, 0.36, 0.1, 0.42)),
    _Obj('dog', AppColors.classes[1], const Rect.fromLTWH(0.73, 0.62, 0.16, 0.16)),
    _Obj('bicycle', AppColors.classes[3], const Rect.fromLTWH(0.42, 0.55, 0.18, 0.2)),
  ];

  @override
  bool get alwaysAnimate => true;

  @override
  void initState() {
    super.initState();
    stage = 4;
  }

  @override
  void tick(double dt) {
    setState(() {
      time += dt;
      if (stage < 4 && running) stage = math.min(4, stage + dt * 0.9);
      if (stage >= 4) running = false;
      // gentle motion so detection feels live
      final car = objs[0];
      final x = 0.06 + 0.06 * (1 + math.sin(time * 0.5));
      car.box = Rect.fromLTWH(x, car.box.top, car.box.width, car.box.height);
      final p = objs[1];
      p.box = Rect.fromLTWH(0.58 + 0.03 * math.sin(time * 0.8), p.box.top, p.box.width, p.box.height);
    });
  }

  List<_Det> _candidates() {
    final dets = <_Det>[];
    for (var o = 0; o < objs.length; o++) {
      final r = math.Random(o * 31 + 7);
      final ob = objs[o];
      final n = 4 + r.nextInt(3);
      for (var i = 0; i < n; i++) {
        final j = i == 0 ? 0.0 : 1.0;
        final dx = (r.nextDouble() - 0.5) * 0.35 * j * ob.box.width;
        final dy = (r.nextDouble() - 0.5) * 0.35 * j * ob.box.height;
        final sw = 1 + (r.nextDouble() - 0.5) * 0.4 * j, sh = 1 + (r.nextDouble() - 0.5) * 0.4 * j;
        final b = Rect.fromCenter(center: ob.box.center + Offset(dx, dy), width: ob.box.width * sw, height: ob.box.height * sh);
        final conf = i == 0 ? 0.86 + r.nextDouble() * 0.12 : 0.25 + r.nextDouble() * 0.6;
        dets.add(_Det(o, ob.cls, ob.color, b, conf));
      }
    }
    // false positives
    final r = math.Random(99);
    for (var i = 0; i < 5; i++) {
      final b = Rect.fromLTWH(r.nextDouble() * 0.8, r.nextDouble() * 0.6, 0.08 + r.nextDouble() * 0.15, 0.08 + r.nextDouble() * 0.15);
      final o = objs[r.nextInt(objs.length)];
      dets.add(_Det(-1, o.cls, o.color, b, 0.08 + r.nextDouble() * 0.3));
    }
    dets.sort((a, b) => b.conf.compareTo(a.conf));
    return dets;
  }

  List<_Det> _process() {
    final dets = _candidates().where((d) => d.conf >= confThr).toList();
    if (nms) {
      for (var i = 0; i < dets.length; i++) {
        if (dets[i].suppressed) continue;
        for (var j = i + 1; j < dets.length; j++) {
          if (!dets[j].suppressed && dets[j].cls == dets[i].cls && iou(dets[i].box, dets[j].box) > iouThr) {
            dets[j].suppressed = true;
          }
        }
      }
    }
    return dets;
  }

  @override
  Widget build(BuildContext context) {
    final dets = _process();
    final kept = dets.where((d) => !d.suppressed).toList();
    final tp = kept.where((d) => d.obj >= 0).map((d) => d.obj).toSet().length;
    final stageNames = ['Image', 'S×S grid', 'Raw boxes', 'Threshold + NMS', 'Detections'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(color: AppColors.tipBg, borderRadius: BorderRadius.circular(12)),
          child: const Row(
            children: [
              Icon(Icons.photo_camera_rounded, color: AppColors.tip, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'On a phone this lab runs YOLO live on the camera (TensorFlow Lite). Demo scene shown here.',
                  style: TextStyle(color: Color(0xFF174EA6), fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        SimPanel(
          aspectRatio: 4 / 3,
          overlay: [
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(color: Color(0xFFFF3B30), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'LIVE · ${(28 + 3 * math.sin(time)).round()} FPS',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ],
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              return GestureDetector(
                onTapDown: (d) => setState(() {
                  final cx = (d.localPosition.dx / size.width * grid).floor();
                  final cy = (d.localPosition.dy / size.height * grid).floor();
                  final id = cy * grid + cx;
                  selectedCell = selectedCell == id ? null : id;
                }),
                child: CustomPaint(size: size, painter: _ScenePainter(objs, dets, stage, grid, time, selectedCell)),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // pipeline stages
        Row(
          children: [
            for (var i = 0; i < stageNames.length; i++)
              Expanded(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: stage >= i ? AppColors.maroon : AppColors.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stageNames[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: stage.floor() == i ? FontWeight.w800 : FontWeight.w500,
                        color: stage >= i ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SimControls(
          running: running,
          playLabel: 'Detect',
          onPlay: () => setState(() {
            if (!running) stage = 0;
            running = !running;
          }),
          onReset: () => setState(() {
            running = false;
            stage = 0;
          }),
          extra: [
            FilterChip(
              selected: nms,
              onSelected: (v) => setState(() => nms = v),
              label: const Text('NMS'),
              selectedColor: AppColors.blush,
              checkmarkColor: AppColors.maroon,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Confidence',
          value: confThr,
          min: 0.05,
          max: 0.95,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) => setState(() => confThr = v),
        ),
        SimSlider(
          label: 'IoU (NMS)',
          value: iouThr,
          min: 0.1,
          max: 0.9,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) => setState(() => iouThr = v),
        ),
        SimSlider(
          label: 'Grid S',
          value: grid.toDouble(),
          min: 3,
          max: 13,
          divisions: 5,
          format: (v) => '${v.round()}×${v.round()}',
          onChanged: (v) => setState(() {
            grid = v.round();
            selectedCell = null;
          }),
        ),
        MetricRow([
          Metric('Boxes shown', '${stage >= 3 ? kept.length : dets.length}', color: AppColors.ink),
          Metric('Suppressed', '${dets.length - kept.length}', color: AppColors.wrong),
          Metric('Objects found', '$tp / ${objs.length}', color: AppColors.right),
        ]),
        const SizedBox(height: 10),
        const HintBanner('Tap a grid cell to see which object it is responsible for (the cell containing the box centre).'),
      ],
    );
  }
}

class _ScenePainter extends CustomPainter {
  final List<_Obj> objs;
  final List<_Det> dets;
  final double stage, time;
  final int grid;
  final int? selectedCell;
  _ScenePainter(this.objs, this.dets, this.stage, this.grid, this.time, this.selectedCell);

  Rect _px(Rect r, Size s) => Rect.fromLTWH(r.left * s.width, r.top * s.height, r.width * s.width, r.height * s.height);

  void _scene(Canvas canvas, Size s) {
    final sky = Rect.fromLTWH(0, 0, s.width, s.height * 0.62);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2B3A67), Color(0xFFF6A97A)],
        ).createShader(sky),
    );
    // sun
    canvas.drawCircle(Offset(s.width * 0.82, s.height * 0.22), s.width * 0.07, Paint()..color = const Color(0xFFFFE08A));
    // buildings
    final r = math.Random(4);
    for (var i = 0; i < 9; i++) {
      final w = s.width * (0.07 + r.nextDouble() * 0.07);
      final h = s.height * (0.15 + r.nextDouble() * 0.28);
      final x = i * s.width / 8.5;
      canvas.drawRect(Rect.fromLTWH(x, s.height * 0.62 - h, w, h), Paint()..color = const Color(0xFF2A2F4F).withValues(alpha: 0.8));
      for (var k = 0; k < 4; k++) {
        if (r.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(x + w * 0.25, s.height * 0.62 - h + 8 + k * 14, w * 0.18, 6),
            Paint()..color = const Color(0x66FFE08A),
          );
        }
      }
    }
    // road
    final road = Rect.fromLTWH(0, s.height * 0.62, s.width, s.height * 0.38);
    canvas.drawRect(road, Paint()..color = const Color(0xFF3A3F55));
    for (var i = 0; i < 8; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * s.width / 7 - (time * 20 % (s.width / 7)), s.height * 0.86, s.width / 14, 4),
        Paint()..color = Colors.white54,
      );
    }
    // tree
    canvas.drawRect(Rect.fromLTWH(s.width * 0.53, s.height * 0.4, 6, s.height * 0.22), Paint()..color = const Color(0xFF5D4037));
    canvas.drawCircle(Offset(s.width * 0.535, s.height * 0.38), s.width * 0.05, Paint()..color = const Color(0xFF2E7D32));

    for (final o in objs) {
      final b = _px(o.box, s);
      switch (o.cls) {
        case 'car':
          final body = RRect.fromRectAndRadius(
            Rect.fromLTWH(b.left, b.top + b.height * 0.35, b.width, b.height * 0.45),
            const Radius.circular(10),
          );
          final cab = RRect.fromRectAndRadius(
            Rect.fromLTWH(b.left + b.width * 0.2, b.top, b.width * 0.55, b.height * 0.45),
            const Radius.circular(12),
          );
          canvas.drawRRect(cab, Paint()..color = const Color(0xFFD84315));
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(b.left + b.width * 0.26, b.top + b.height * 0.08, b.width * 0.43, b.height * 0.3),
              const Radius.circular(8),
            ),
            Paint()..color = const Color(0xFFB3E5FC),
          );
          canvas.drawRRect(body, Paint()..color = const Color(0xFFFF7043));
          for (final fx in [0.22, 0.78]) {
            canvas.drawCircle(
              Offset(b.left + b.width * fx, b.bottom - b.height * 0.16),
              b.height * 0.18,
              Paint()..color = const Color(0xFF212121),
            );
            canvas.drawCircle(Offset(b.left + b.width * fx, b.bottom - b.height * 0.16), b.height * 0.07, Paint()..color = Colors.grey);
          }
        case 'person':
          final cx = b.center.dx;
          final step = math.sin(time * 4) * b.width * 0.25;
          final limb = Paint()
            ..color = const Color(0xFF263238)
            ..strokeWidth = b.width * 0.18
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(cx, b.top + b.height * 0.62), Offset(cx - step, b.bottom - 2), limb);
          canvas.drawLine(Offset(cx, b.top + b.height * 0.62), Offset(cx + step, b.bottom - 2), limb);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(cx - b.width * 0.3, b.top + b.height * 0.2, b.width * 0.6, b.height * 0.45),
              const Radius.circular(8),
            ),
            Paint()..color = const Color(0xFF7E57C2),
          );
          canvas.drawCircle(Offset(cx, b.top + b.height * 0.11), b.width * 0.28, Paint()..color = const Color(0xFFFFCC80));
        case 'dog':
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(b.left + b.width * 0.1, b.top + b.height * 0.35, b.width * 0.7, b.height * 0.35),
              const Radius.circular(10),
            ),
            Paint()..color = const Color(0xFF8D6E63),
          );
          canvas.drawCircle(
            Offset(b.left + b.width * 0.8, b.top + b.height * 0.3),
            b.height * 0.22,
            Paint()..color = const Color(0xFF8D6E63),
          );
          final leg = Paint()
            ..color = const Color(0xFF6D4C41)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round;
          for (final fx in [0.2, 0.35, 0.6, 0.72]) {
            canvas.drawLine(Offset(b.left + b.width * fx, b.top + b.height * 0.65), Offset(b.left + b.width * fx, b.bottom - 2), leg);
          }
          canvas.drawLine(
            Offset(b.left + b.width * 0.12, b.top + b.height * 0.42),
            Offset(b.left, b.top + b.height * (0.2 + 0.05 * math.sin(time * 10))),
            leg,
          );
        case 'bicycle':
          final wheel = Paint()
            ..color = const Color(0xFF90CAF9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3;
          final r = b.height * 0.3;
          canvas.drawCircle(Offset(b.left + r, b.bottom - r), r, wheel);
          canvas.drawCircle(Offset(b.right - r, b.bottom - r), r, wheel);
          final frame = Paint()
            ..color = const Color(0xFF42A5F5)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke;
          canvas.drawPath(
            Path()
              ..moveTo(b.left + r, b.bottom - r)
              ..lineTo(b.center.dx, b.top + b.height * 0.35)
              ..lineTo(b.right - r, b.bottom - r)
              ..moveTo(b.center.dx, b.top + b.height * 0.35)
              ..lineTo(b.center.dx - 4, b.top + b.height * 0.15),
            frame,
          );
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _scene(canvas, size);
    if (stage >= 1) {
      final a = (stage - 1).clamp(0.0, 1.0);
      final gp = Paint()
        ..color = Colors.white.withValues(alpha: 0.35 * a)
        ..strokeWidth = 1;
      for (var i = 1; i < grid; i++) {
        canvas.drawLine(Offset(size.width * i / grid, 0), Offset(size.width * i / grid, size.height), gp);
        canvas.drawLine(Offset(0, size.height * i / grid), Offset(size.width, size.height * i / grid), gp);
      }
      // responsible cells
      for (final o in objs) {
        final cx = (o.box.center.dx * grid).floor(), cy = (o.box.center.dy * grid).floor();
        final cell = Rect.fromLTWH(cx * size.width / grid, cy * size.height / grid, size.width / grid, size.height / grid);
        canvas.drawRect(cell, Paint()..color = o.color.withValues(alpha: 0.35 * a));
        canvas.drawCircle(_px(o.box, size).center, 3.5, Paint()..color = o.color.withValues(alpha: a));
      }
      if (selectedCell != null) {
        final cx = selectedCell! % grid, cy = selectedCell! ~/ grid;
        final cell = Rect.fromLTWH(cx * size.width / grid, cy * size.height / grid, size.width / grid, size.height / grid);
        canvas.drawRect(
          cell,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        final owner = objs.where((o) => (o.box.center.dx * grid).floor() == cx && (o.box.center.dy * grid).floor() == cy).toList();
        paintLabel(
          canvas,
          owner.isEmpty ? 'background' : 'predicts: ${owner.first.cls}',
          cell.bottomLeft + const Offset(2, 3),
          color: Colors.white,
          size: 10.5,
          weight: FontWeight.w800,
          bg: Colors.black87,
        );
      }
    }
    if (stage >= 2) {
      final a = (stage - 2).clamp(0.0, 1.0);
      final post = stage >= 3;
      final fade = (stage - 3).clamp(0.0, 1.0);
      for (final d in dets) {
        double alpha = a;
        if (post && d.suppressed) alpha = a * (1 - fade) * 0.9;
        if (alpha <= 0.01) continue;
        final r = _px(d.box, size);
        final strong = !post || !d.suppressed;
        final c = d.color.withValues(alpha: alpha * (strong ? 1 : 0.6));
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(4)),
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = strong && post ? 2.8 : 1.4,
        );
        if (!post || !d.suppressed) {
          if (post) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(r, const Radius.circular(4)),
              Paint()..color = d.color.withValues(alpha: 0.12 * alpha),
            );
          }
          final label = '${d.cls} ${d.conf.toStringAsFixed(2)}';
          final tp = TextPainter(
            text: TextSpan(
              text: label,
              style: const TextStyle(color: Colors.black, fontSize: 10.5, fontWeight: FontWeight.w800),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          if (post || d.conf > 0.6) {
            final lr = Rect.fromLTWH(r.left, r.top - tp.height - 3, tp.width + 8, tp.height + 3);
            canvas.drawRRect(
              RRect.fromRectAndCorners(lr, topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
              Paint()..color = c,
            );
            tp.paint(canvas, Offset(lr.left + 4, lr.top + 1.5));
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
