import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'logistic_regression_sim.dart' show LabeledPoint, blobs;
import 'sim_kit.dart';

class KnnSim extends StatefulWidget {
  const KnnSim({super.key});
  @override
  State<KnnSim> createState() => _KnnSimState();
}

class _KnnSimState extends State<KnnSim> with TickerProviderStateMixin, SimLoop {
  final _rng = math.Random(11);
  late List<LabeledPoint> pts;
  Offset query = const Offset(0.5, 0.5);
  int k = 5;
  int brush = 0;
  bool _dragQuery = false;
  static const n = 40;
  List<double>? _field; // per-vertex class mix packed as [r,g,b]
  double pulse = 0;

  @override
  bool get alwaysAnimate => true;

  @override
  void tick(double dt) => setState(() => pulse = (pulse + dt) % 2);

  @override
  void initState() {
    super.initState();
    _seed();
  }

  void _seed() {
    pts = blobs(_rng, const [Offset(0.27, 0.7), Offset(0.72, 0.68), Offset(0.5, 0.26)], 12, 0.12);
    _field = null;
  }

  List<(LabeledPoint, double)> _neighbours(Offset q, int kk) {
    final d = [for (final p in pts) (p, (p.p - q).distance)]..sort((a, b) => a.$2.compareTo(b.$2));
    return d.take(kk).toList();
  }

  List<int> _votes(Offset q) {
    final v = [0, 0, 0];
    for (final (p, _) in _neighbours(q, k)) {
      v[p.label]++;
    }
    return v;
  }

  void _buildField() {
    final f = <double>[];
    for (var j = 0; j <= n; j++) {
      for (var i = 0; i <= n; i++) {
        final v = _votes(Offset(i / n, j / n));
        final total = v.fold(0, (a, b) => a + b).toDouble();
        f.addAll([v[0] / total, v[1] / total, v[2] / total]);
      }
    }
    _field = f;
  }

  Color _fieldColor(double x, double y) {
    final i = (x * n).round(), j = (y * n).round();
    final idx = (j * (n + 1) + i) * 3;
    final f = _field!;
    var r = 0.0, g = 0.0, b = 0.0, maxShare = 0.0;
    for (var c = 0; c < 3; c++) {
      final s = f[idx + c];
      final col = AppColors.classes[c];
      r += col.r * s;
      g += col.g * s;
      b += col.b * s;
      maxShare = math.max(maxShare, s);
    }
    final mix = Color.from(alpha: 1, red: r, green: g, blue: b);
    return Color.lerp(AppColors.simBg, mix, 0.18 + 0.4 * maxShare)!;
  }

  @override
  Widget build(BuildContext context) {
    if (_field == null) _buildField();
    final votes = _votes(query);
    final winner = votes.indexOf(votes.reduce(math.max));
    final total = votes.fold(0, (a, b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.05,
          caption: 'Drag the white point',
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              final vp = PlotSpace(size);
              return SimTouch(
                onDown: (local) {
                  if ((vp.toPx(query) - local).distance < 34) {
                    _dragQuery = true;
                  } else {
                    setState(() {
                      pts.add(LabeledPoint(vp.toData(local), brush));
                      _field = null;
                    });
                  }
                },
                onMove: (local) {
                  if (_dragQuery) setState(() => query = vp.toData(local));
                },
                onUp: () => _dragQuery = false,
                child: CustomPaint(size: size, painter: _KnnPainter(pts, query, _neighbours(query, k), winner, _fieldColor, pulse)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Neighbour vote', style: TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  const Text('Prediction  ', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.classes[winner], borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      ['Rose', 'Teal', 'Amber'][winner],
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 22,
                  child: Row(
                    children: [
                      for (var c = 0; c < 3; c++)
                        if (votes[c] > 0)
                          Expanded(
                            flex: votes[c],
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              color: AppColors.classes[c],
                              alignment: Alignment.center,
                              child: Text(
                                '${votes[c]}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text('$total nearest points voted', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'K',
          value: k.toDouble(),
          min: 1,
          max: 15,
          divisions: 14,
          format: (v) => v.round().toString(),
          onChanged: (v) => setState(() {
            k = v.round();
            _field = null;
          }),
        ),
        Row(
          children: [
            const Text('Tap adds:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            Expanded(
              child: SegmentPicker<int>(
                items: [(0, 'Rose', AppColors.classes[0]), (1, 'Teal', AppColors.classes[1]), (2, 'Amber', AppColors.classes[2])],
                value: brush,
                onChanged: (v) => setState(() => brush = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            SimButton(icon: Icons.shuffle_rounded, label: 'New data', onTap: () => setState(_seed)),
            SimButton(
              icon: Icons.blur_on_rounded,
              label: 'Add noise',
              onTap: () => setState(() {
                for (var i = 0; i < 6; i++) {
                  pts.add(LabeledPoint(Offset(_rng.nextDouble(), _rng.nextDouble()), _rng.nextInt(3)));
                }
                _field = null;
              }),
            ),
          ],
        ),
      ],
    );
  }
}

class _KnnPainter extends CustomPainter {
  final List<LabeledPoint> pts;
  final Offset query;
  final List<(LabeledPoint, double)> nbrs;
  final int winner;
  final Color Function(double, double) field;
  final double pulse;
  _KnnPainter(this.pts, this.query, this.nbrs, this.winner, this.field, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    paintField(canvas, size, _KnnSimState.n, field);
    paintGrid(canvas, size);
    final vp = PlotSpace(size);
    final q = vp.toPx(query);
    final radius = nbrs.isEmpty ? 0.0 : nbrs.last.$2 * size.width;
    // neighbourhood circle (x-scale; plot is near-square)
    canvas.drawCircle(q, radius, Paint()..color = Colors.white.withValues(alpha: 0.05));
    canvas.drawCircle(
      q,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // pulse ring
    final t = pulse / 2;
    canvas.drawCircle(
      q,
      14 + t * 30,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.4 * (1 - t))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final nbrSet = nbrs.map((e) => e.$1).toSet();
    for (final (p, _) in nbrs) {
      canvas.drawLine(
        q,
        vp.toPx(p.p),
        Paint()
          ..color = AppColors.classes[p.label].withValues(alpha: 0.8)
          ..strokeWidth = 1.8,
      );
    }
    for (final p in pts) {
      paintGlowDot(canvas, vp.toPx(p.p), AppColors.classes[p.label], r: nbrSet.contains(p) ? 7 : 5.5, ring: nbrSet.contains(p));
    }
    canvas.drawCircle(q, 13, Paint()..color = AppColors.classes[winner].withValues(alpha: 0.35));
    canvas.drawCircle(q, 9, Paint()..color = Colors.white);
    canvas.drawCircle(q, 4.5, Paint()..color = AppColors.classes[winner]);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
