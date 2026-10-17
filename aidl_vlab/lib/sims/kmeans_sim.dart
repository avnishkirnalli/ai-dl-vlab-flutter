import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'logistic_regression_sim.dart' show blobs;
import 'sim_kit.dart';

class KMeansSim extends StatefulWidget {
  const KMeansSim({super.key});
  @override
  State<KMeansSim> createState() => _KMeansSimState();
}

class _KMeansSimState extends State<KMeansSim> with TickerProviderStateMixin, SimLoop {
  final _rng = math.Random(3);
  late List<Offset> pts;
  late List<int> assign;
  List<Offset> centroids = [];
  List<Offset> shown = []; // animated centroid positions
  int k = 3;
  bool nextIsAssign = true;
  bool converged = false;
  bool plusPlus = false;
  int iteration = 0;
  final wcss = <double>[];
  double _acc = 0;
  double flash = 0; // assignment-line flash

  @override
  bool get alwaysAnimate => true;

  @override
  void initState() {
    super.initState();
    _seed();
  }

  void _seed() {
    final nBlobs = 3 + _rng.nextInt(3);
    final centers = List.generate(nBlobs, (_) => Offset(0.15 + _rng.nextDouble() * 0.7, 0.15 + _rng.nextDouble() * 0.7));
    pts = blobs(_rng, centers, 60 ~/ nBlobs + 4, 0.075).map((e) => e.p).toList();
    _init();
  }

  void _init() {
    assign = List.filled(pts.length, -1);
    iteration = 0;
    converged = false;
    nextIsAssign = true;
    wcss.clear();
    if (plusPlus) {
      centroids = [pts[_rng.nextInt(pts.length)]];
      while (centroids.length < k) {
        final d2 = pts.map((p) => centroids.map((c) => (p - c).distanceSquared).reduce(math.min)).toList();
        final total = d2.reduce((a, b) => a + b);
        var r = _rng.nextDouble() * total;
        var idx = 0;
        while (idx < d2.length - 1 && (r -= d2[idx]) > 0) {
          idx++;
        }
        centroids.add(pts[idx]);
      }
    } else {
      centroids = List.generate(k, (_) => Offset(0.1 + _rng.nextDouble() * 0.8, 0.1 + _rng.nextDouble() * 0.8));
    }
    shown = [...centroids];
  }

  int _nearest(Offset p) {
    var best = 0;
    var bd = double.infinity;
    for (var i = 0; i < centroids.length; i++) {
      final d = (p - centroids[i]).distanceSquared;
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    return best;
  }

  double _wcss() {
    var s = 0.0;
    for (var i = 0; i < pts.length; i++) {
      if (assign[i] >= 0) s += (pts[i] - centroids[assign[i]]).distanceSquared;
    }
    return s;
  }

  void _step() {
    if (converged) return;
    if (nextIsAssign) {
      var changed = false;
      for (var i = 0; i < pts.length; i++) {
        final n = _nearest(pts[i]);
        if (n != assign[i]) changed = true;
        assign[i] = n;
      }
      flash = 1;
      if (!changed && iteration > 0) {
        converged = true;
        running = false;
      }
      wcss.add(_wcss());
    } else {
      for (var c = 0; c < k; c++) {
        var sum = Offset.zero;
        var n = 0;
        for (var i = 0; i < pts.length; i++) {
          if (assign[i] == c) {
            sum += pts[i];
            n++;
          }
        }
        if (n > 0) centroids[c] = sum / n.toDouble();
      }
      iteration++;
      wcss.add(_wcss());
    }
    nextIsAssign = !nextIsAssign;
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < shown.length && i < centroids.length; i++) {
      shown[i] = Offset.lerp(shown[i], centroids[i], 1 - math.pow(0.0005, dt).toDouble())!;
    }
    flash = math.max(0, flash - dt * 1.6);
    if (running) {
      _acc += dt;
      if (_acc > 0.55) {
        _acc = 0;
        _step();
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final phase = converged
        ? 'Converged ✓'
        : iteration == 0 && nextIsAssign
        ? 'Ready — next: assign points'
        : nextIsAssign
        ? 'Next: assign points to nearest ★'
        : 'Next: move ★ to cluster mean';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.05,
          caption: 'Tap to add points',
          overlay: [
            Positioned(
              right: 12,
              top: 10,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: converged ? AppColors.right : Colors.black45, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  phase,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              return SimTouch(
                onDown: (local) => setState(() {
                  pts.add(PlotSpace(size).toData(local));
                  assign.add(-1);
                  converged = false;
                }),
                child: CustomPaint(size: size, painter: _KMeansPainter(pts, assign, shown, flash, iteration > 0 || !nextIsAssign)),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SimControls(
          running: running,
          playLabel: 'Run',
          onPlay: converged ? null : toggleRun,
          onStep: () => setState(_step),
          onReset: () => setState(() {
            running = false;
            _init();
          }),
          extra: [SimButton(icon: Icons.shuffle_rounded, label: 'New data', onTap: () => setState(_seed))],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'K clusters',
          value: k.toDouble(),
          min: 2,
          max: 6,
          divisions: 4,
          format: (v) => v.round().toString(),
          onChanged: (v) => setState(() {
            k = v.round();
            running = false;
            _init();
          }),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: plusPlus,
          activeTrackColor: AppColors.maroon,
          title: const Text('k-means++ initialisation', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
          subtitle: const Text('Spread starting centroids apart', style: TextStyle(fontSize: 12.5)),
          onChanged: (v) => setState(() {
            plusPlus = v;
            running = false;
            _init();
          }),
        ),
        MetricRow([
          Metric('Iteration', '$iteration', color: AppColors.ink),
          Metric('WCSS', wcss.isEmpty ? '—' : wcss.last.toStringAsFixed(3)),
          Metric('Points', '${pts.length}', color: AppColors.tip),
        ]),
        const SizedBox(height: 10),
        Sparkline(values: wcss, label: 'Within-cluster sum of squares'),
      ],
    );
  }
}

class _KMeansPainter extends CustomPainter {
  final List<Offset> pts;
  final List<int> assign;
  final List<Offset> cents;
  final double flash;
  final bool showRegions;
  _KMeansPainter(this.pts, this.assign, this.cents, this.flash, this.showRegions);

  @override
  void paint(Canvas canvas, Size size) {
    if (showRegions) {
      paintField(canvas, size, 56, (x, y) {
        var best = 0;
        var bd = double.infinity;
        for (var i = 0; i < cents.length; i++) {
          final d = (Offset(x, y) - cents[i]).distanceSquared;
          if (d < bd) {
            bd = d;
            best = i;
          }
        }
        return Color.lerp(AppColors.simBg, AppColors.classes[best], 0.2)!;
      });
    }
    paintGrid(canvas, size);
    final vp = PlotSpace(size);
    if (flash > 0) {
      for (var i = 0; i < pts.length; i++) {
        if (assign[i] < 0 || assign[i] >= cents.length) continue;
        canvas.drawLine(
          vp.toPx(pts[i]),
          vp.toPx(cents[assign[i]]),
          Paint()
            ..color = AppColors.classes[assign[i]].withValues(alpha: 0.45 * flash)
            ..strokeWidth = 1.2,
        );
      }
    }
    for (var i = 0; i < pts.length; i++) {
      final a = assign[i];
      final color = a < 0 ? const Color(0xFFB8BED6) : AppColors.classes[a];
      paintGlowDot(canvas, vp.toPx(pts[i]), color, r: 4.6);
    }
    for (var i = 0; i < cents.length; i++) {
      paintStar(canvas, vp.toPx(cents[i]), 12, AppColors.classes[i]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
