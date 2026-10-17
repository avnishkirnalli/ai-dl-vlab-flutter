import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'sim_kit.dart';

const _names = [
  'nose', 'leftEye', 'rightEye', 'leftEar', 'rightEar', //
  'leftShoulder', 'rightShoulder', 'leftElbow', 'rightElbow', 'leftWrist', 'rightWrist',
  'leftHip', 'rightHip', 'leftKnee', 'rightKnee', 'leftAnkle', 'rightAnkle',
];

const _edges = [
  (5, 6), (5, 7), (7, 9), (6, 8), (8, 10), (5, 11), (6, 12), (11, 12), //
  (11, 13), (13, 15), (12, 14), (14, 16), (0, 1), (0, 2), (1, 3), (2, 4),
];

enum Pose { idle, wave, squat, jump }

class PoseNetSim extends StatefulWidget {
  const PoseNetSim({super.key});
  @override
  State<PoseNetSim> createState() => _PoseNetSimState();
}

class _PoseNetSimState extends State<PoseNetSim> with TickerProviderStateMixin, SimLoop {
  double t = 0;
  Pose pose = Pose.wave;
  bool heatmap = false;
  bool silhouette = true;
  double thr = 0.3;
  int? selected;

  @override
  bool get alwaysAnimate => true;

  @override
  void initState() {
    super.initState();
    running = true;
  }

  @override
  void tick(double dt) {
    if (running) setState(() => t += dt);
  }

  /// Returns 17 keypoints (normalised, y down) + confidence.
  (List<Offset>, List<double>) _keypoints() {
    final ph = t * 2.2;
    var hip = const Offset(0.5, 0.6);
    double armL = 0.25, armR = 0.25, foreL = 0.1, foreR = 0.1; // angles from straight down (rad), outward positive
    double thigh = 0.08, shin = 0.0;
    switch (pose) {
      case Pose.idle:
        hip += Offset(0, 0.004 * math.sin(ph));
        armL = armR = 0.22 + 0.03 * math.sin(ph);
        foreL = foreR = 0.12;
      case Pose.wave:
        armR = 0.3;
        foreR = 0.15;
        armL = 2.4; // raised
        foreL = 2.75 + 0.45 * math.sin(ph * 2.2);
      case Pose.squat:
        final s = (1 - math.cos(ph)) / 2;
        hip += Offset(0, 0.11 * s);
        thigh = 0.08 + 1.0 * s;
        shin = -0.05 - 0.15 * s;
        armL = armR = 0.3 + 1.0 * s;
        foreL = foreR = armL + 0.3 * s;
      case Pose.jump:
        final s = math.max(0.0, math.sin(ph));
        hip += Offset(0, -0.1 * s);
        armL = armR = 0.4 + 2.3 * s;
        foreL = foreR = armL + 0.2;
        thigh = 0.1 + 0.25 * s;
        shin = thigh - 0.15 * s;
    }
    final sh = hip + const Offset(0, -0.24);
    Offset limb(Offset from, double ang, double len, int side) => from + Offset(side * math.sin(ang) * len, math.cos(ang) * len);
    // side: +1 = image right (person's left)
    final lS = sh + const Offset(0.085, 0), rS = sh + const Offset(-0.085, 0);
    final lE = limb(lS, armL, 0.13, 1), rE = limb(rS, armR, 0.13, -1);
    final lW = limb(lE, foreL, 0.12, 1), rW = limb(rE, foreR, 0.12, -1);
    final lH = hip + const Offset(0.055, 0), rH = hip + const Offset(-0.055, 0);
    final lK = limb(lH, thigh, 0.15, 1), rK = limb(rH, thigh, 0.15, -1);
    final lA = limb(lK, shin, 0.15, 1), rA = limb(rK, shin, 0.15, -1);
    final nose = sh + const Offset(0, -0.1);
    final pts = [
      nose,
      nose + const Offset(0.018, -0.016),
      nose + const Offset(-0.018, -0.016),
      nose + const Offset(0.042, -0.004),
      nose + const Offset(-0.042, -0.004),
      lS,
      rS,
      lE,
      rE,
      lW,
      rW,
      lH,
      rH,
      lK,
      rK,
      lA,
      rA,
    ];
    final conf = List<double>.generate(17, (i) {
      final wobble = 0.05 * math.sin(t * 3 + i * 1.7);
      if (i == 3 || i == 4) return 0.5 + wobble * 2; // ears often half-visible
      if (pose == Pose.wave && i == 9) return 0.55 + 0.35 * math.sin(ph * 2.2).abs() - 0.25; // motion blur
      if (pose == Pose.squat && (i == 15 || i == 16)) return 0.35 + wobble * 3; // feet partly occluded
      if (i == 10 && math.sin(t * 0.7) > 0.6) return 0.15; // right wrist occluded sometimes
      return 0.88 + wobble;
    });
    return (pts, conf.map((c) => c.clamp(0.02, 0.99)).toList());
  }

  @override
  Widget build(BuildContext context) {
    final (pts, conf) = _keypoints();
    final visible = conf.where((c) => c >= thr).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 0.92,
          overlay: [
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  'Keypoints $visible / 17',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (selected != null)
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    '${_names[selected!]} · ${conf[selected!].toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
          ],
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              return GestureDetector(
                onTapDown: (d) {
                  final s = size.height;
                  final ox = (size.width - s) / 2;
                  var best = -1;
                  var bd = 28.0;
                  for (var i = 0; i < 17; i++) {
                    final p = Offset(ox + pts[i].dx * s, pts[i].dy * s);
                    final dd = (p - d.localPosition).distance;
                    if (dd < bd) {
                      bd = dd;
                      best = i;
                    }
                  }
                  setState(() => selected = best < 0 ? null : best);
                },
                child: CustomPaint(size: size, painter: _PosePainter(pts, conf, thr, heatmap, silhouette, selected, t)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SegmentPicker<Pose>(
          items: const [(Pose.idle, 'Stand', null), (Pose.wave, 'Wave 👋', null), (Pose.squat, 'Squat', null), (Pose.jump, 'Jump', null)],
          value: pose,
          onChanged: (v) => setState(() {
            pose = v;
            t = 0;
          }),
        ),
        const SizedBox(height: 8),
        SimControls(
          running: running,
          playLabel: 'Play',
          onPlay: toggleRun,
          onReset: () => setState(() => t = 0),
          extra: [
            FilterChip(
              selected: heatmap,
              onSelected: (v) => setState(() => heatmap = v),
              label: const Text('Heatmap'),
              selectedColor: AppColors.blush,
              checkmarkColor: AppColors.maroon,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            FilterChip(
              selected: silhouette,
              onSelected: (v) => setState(() => silhouette = v),
              label: const Text('Person'),
              selectedColor: AppColors.blush,
              checkmarkColor: AppColors.maroon,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Min confidence',
          value: thr,
          min: 0,
          max: 0.95,
          format: (v) => v.toStringAsFixed(2),
          onChanged: (v) => setState(() => thr = v),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              for (var i = 0; i < 17; i += 2)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      for (final j in [i, i + 1])
                        Expanded(
                          child: j >= 17
                              ? const SizedBox()
                              : GestureDetector(
                                  onTap: () => setState(() => selected = j),
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 10),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 86,
                                          child: Text(
                                            _names[j],
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: selected == j ? FontWeight.w900 : FontWeight.w600,
                                              color: conf[j] >= thr ? AppColors.ink : AppColors.muted,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(4),
                                            child: LinearProgressIndicator(
                                              value: conf[j],
                                              minHeight: 7,
                                              backgroundColor: AppColors.line,
                                              color: conf[j] >= thr ? AppColors.right : AppColors.wrong.withValues(alpha: 0.6),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PosePainter extends CustomPainter {
  final List<Offset> pts;
  final List<double> conf;
  final double thr, t;
  final bool heatmap, silhouette;
  final int? selected;
  _PosePainter(this.pts, this.conf, this.thr, this.heatmap, this.silhouette, this.selected, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // room backdrop
    final floorY = size.height * 0.86;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, floorY),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF243056), Color(0xFF1A2140)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRect(Rect.fromLTWH(0, floorY, size.width, size.height - floorY), Paint()..color = const Color(0xFF141A30));
    final s = size.height;
    final ox = (size.width - s) / 2;
    Offset px(Offset p) => Offset(ox + p.dx * s, p.dy * s);
    // floor shadow
    final feetY = math.max(pts[15].dy, pts[16].dy);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(px(pts[11]).dx - 0.0275 * s, floorY + 6),
        width: s * 0.22 * (1 - (0.84 - feetY).clamp(0, 0.2) * 2),
        height: 10,
      ),
      Paint()..color = Colors.black38,
    );

    if (silhouette) {
      final body = Paint()
        ..color = const Color(0xFF5C6BC0).withValues(alpha: 0.55)
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      void limb(int a, int b, double w) => canvas.drawLine(px(pts[a]), px(pts[b]), body..strokeWidth = w * s);
      // torso
      final torso = Path()
        ..moveTo(px(pts[5]).dx, px(pts[5]).dy)
        ..lineTo(px(pts[6]).dx, px(pts[6]).dy)
        ..lineTo(px(pts[12]).dx, px(pts[12]).dy)
        ..lineTo(px(pts[11]).dx, px(pts[11]).dy)
        ..close();
      canvas.drawPath(torso, Paint()..color = const Color(0xFF5C6BC0).withValues(alpha: 0.55));
      canvas.drawPath(torso, body..strokeWidth = 0.05 * s);
      for (final (a, b) in [(5, 7), (7, 9), (6, 8), (8, 10)]) {
        limb(a, b, 0.045);
      }
      for (final (a, b) in [(11, 13), (13, 15), (12, 14), (14, 16)]) {
        limb(a, b, 0.06);
      }
      final neck = (px(pts[5]) + px(pts[6])) / 2;
      canvas.drawLine(neck, px(pts[0]), body..strokeWidth = 0.04 * s);
      canvas.drawCircle(px(pts[0]) + Offset(0, -0.012 * s), 0.055 * s, Paint()..color = const Color(0xFF7986CB).withValues(alpha: 0.75));
    }

    if (heatmap) {
      for (var i = 0; i < 17; i++) {
        final c = px(pts[i]);
        final r = s * (0.03 + 0.05 * (1 - conf[i]));
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFE08A).withValues(alpha: 0.85 * conf[i]),
                const Color(0xFFFF5D73).withValues(alpha: 0.4 * conf[i]),
                const Color(0x00FF5D73),
              ],
              stops: const [0, 0.45, 1],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
      }
    }

    Color sideColor(int i) => i == 0 || i <= 4
        ? AppColors.classes[2]
        : i.isOdd
        ? AppColors.classes[1]
        : AppColors.classes[0];

    for (final (a, b) in _edges) {
      if (conf[a] < thr || conf[b] < thr) continue;
      final col = a <= 4
          ? AppColors.classes[2]
          : (a.isOdd && b.isOdd)
          ? AppColors.classes[1]
          : (a.isEven && b.isEven)
          ? AppColors.classes[0]
          : Colors.white;
      canvas.drawLine(
        px(pts[a]),
        px(pts[b]),
        Paint()
          ..color = col.withValues(alpha: 0.35)
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        px(pts[a]),
        px(pts[b]),
        Paint()
          ..color = col
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < 17; i++) {
      final c = px(pts[i]);
      if (conf[i] < thr) {
        canvas.drawCircle(
          c,
          4,
          Paint()
            ..color = Colors.white24
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        continue;
      }
      paintGlowDot(canvas, c, sideColor(i), r: i <= 4 ? 3.6 : 5.2, ring: selected == i);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
