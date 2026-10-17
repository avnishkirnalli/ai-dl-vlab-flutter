import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'field.dart';
import 'logistic_regression_sim.dart' show LabeledPoint;
import 'sim_kit.dart';

class _Node {
  int feature = -1;
  double thr = 0;
  _Node? left, right;
  double prob = 0.5; // P(class 1) at leaf
  bool get leaf => left == null;

  double predict(Offset p) {
    var n = this;
    while (!n.leaf) {
      final v = n.feature == 0 ? p.dx : p.dy;
      n = v < n.thr ? n.left! : n.right!;
    }
    return n.prob;
  }
}

_Node _grow(List<LabeledPoint> data, int depth, int maxDepth, math.Random r) {
  final node = _Node();
  final ones = data.where((d) => d.label == 1).length;
  node.prob = data.isEmpty ? 0.5 : ones / data.length;
  if (depth >= maxDepth || data.length < 3 || ones == 0 || ones == data.length) return node;

  double gini(int a, int n) {
    if (n == 0) return 0;
    final p = a / n;
    return 1 - p * p - (1 - p) * (1 - p);
  }

  // Random feature subset: with 2 features, try a random one first and only
  // fall back to the other if it can't split — de-correlates the trees.
  final features = r.nextBool() ? [0, 1] : [1, 0];
  var best = double.infinity;
  for (final f in features.take(r.nextDouble() < 0.6 ? 1 : 2)) {
    final sorted = [...data]..sort((a, b) => (f == 0 ? a.p.dx : a.p.dy).compareTo(f == 0 ? b.p.dx : b.p.dy));
    var leftOnes = 0;
    for (var i = 1; i < sorted.length; i++) {
      leftOnes += sorted[i - 1].label;
      final v0 = f == 0 ? sorted[i - 1].p.dx : sorted[i - 1].p.dy;
      final v1 = f == 0 ? sorted[i].p.dx : sorted[i].p.dy;
      if (v1 - v0 < 1e-9) continue;
      final score = i * gini(leftOnes, i) + (sorted.length - i) * gini(ones - leftOnes, sorted.length - i);
      if (score < best) {
        best = score;
        node.feature = f;
        node.thr = (v0 + v1) / 2;
      }
    }
  }
  if (node.feature < 0) return node;
  final l = <LabeledPoint>[], rr = <LabeledPoint>[];
  for (final d in data) {
    ((node.feature == 0 ? d.p.dx : d.p.dy) < node.thr ? l : rr).add(d);
  }
  node.left = _grow(l, depth + 1, maxDepth, r);
  node.right = _grow(rr, depth + 1, maxDepth, r);
  return node;
}

class RandomForestSim extends StatefulWidget {
  const RandomForestSim({super.key});
  @override
  State<RandomForestSim> createState() => _RandomForestSimState();
}

class _RandomForestSimState extends State<RandomForestSim> with TickerProviderStateMixin, SimLoop {
  final _rng = math.Random(5);
  late List<LabeledPoint> pts;
  final trees = <_Node>[];
  int target = 12;
  int depth = 4;
  int? selected; // index of individual tree being viewed
  double _acc = 0;
  int brush = 1;

  @override
  void initState() {
    super.initState();
    _seed();
    running = true;
  }

  void _seed() {
    // Two interleaving moons
    pts = [];
    for (var i = 0; i < 26; i++) {
      final t = math.pi * i / 25;
      pts.add(
        LabeledPoint(
          Offset(0.3 + 0.24 * math.cos(t) + (_rng.nextDouble() - .5) * 0.09, 0.45 + 0.26 * math.sin(t) + (_rng.nextDouble() - .5) * 0.09),
          0,
        ),
      );
      pts.add(
        LabeledPoint(
          Offset(
            0.54 + 0.24 * math.cos(t + math.pi) + (_rng.nextDouble() - .5) * 0.09,
            0.6 + 0.26 * math.sin(t + math.pi) + (_rng.nextDouble() - .5) * 0.09,
          ),
          1,
        ),
      );
    }
    trees.clear();
    selected = null;
  }

  void _addTree() {
    final boot = List.generate(pts.length, (_) => pts[_rng.nextInt(pts.length)]);
    trees.add(_grow(boot, 0, depth, _rng));
  }

  void _regrow() {
    trees.clear();
    selected = null;
    for (var i = 0; i < target; i++) {
      _addTree();
    }
  }

  @override
  void tick(double dt) {
    _acc += dt;
    if (_acc > 0.12) {
      _acc = 0;
      if (trees.length < target) {
        _addTree();
      } else {
        running = false;
      }
    }
    setState(() {});
  }

  double _forest(Offset p) {
    if (trees.isEmpty) return 0.5;
    final tree = selected;
    if (tree != null && tree < trees.length) return trees[tree].predict(p);
    var votes = 0.0;
    for (final t in trees) {
      votes += t.predict(p) >= 0.5 ? 1 : 0;
    }
    return votes / trees.length;
  }

  @override
  Widget build(BuildContext context) {
    final acc = trees.isEmpty ? 0.0 : pts.where((q) => (_forest(q.p) >= 0.5 ? 1 : 0) == q.label).length / pts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SimPanel(
          aspectRatio: 1.05,
          caption: selected == null ? 'Forest vote (${trees.length} trees)' : 'Tree #${selected! + 1} alone',
          child: LayoutBuilder(
            builder: (context, c) {
              final size = c.biggest;
              return SimTouch(
                onDown: (local) => setState(() {
                  pts.add(LabeledPoint(PlotSpace(size).toData(local), brush));
                }),
                child: CustomPaint(size: size, painter: _ForestPainter(pts, _forest, trees.isEmpty)),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 74,
          child: trees.isEmpty
              ? const Center(
                  child: Text('Press Grow to plant trees 🌱', style: TextStyle(color: AppColors.muted)),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: trees.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final isForest = i == 0;
                    final isSel = isForest ? selected == null : selected == i - 1;
                    return GestureDetector(
                      onTap: () => setState(() => selected = isForest ? null : i - 1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 66,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSel ? AppColors.maroon : AppColors.line, width: isSel ? 2.4 : 1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: isForest
                            ? Container(
                                color: AppColors.blush,
                                alignment: Alignment.center,
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.forest_rounded, color: AppColors.maroon),
                                    Text(
                                      'Forest',
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.maroon),
                                    ),
                                  ],
                                ),
                              )
                            : CustomPaint(painter: _ForestPainter(const [], trees[i - 1].predict, false, mini: true)),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 10),
        SimControls(
          running: running,
          playLabel: 'Grow',
          onPlay: () => setState(() {
            if (!running && trees.length >= target) {
              trees.clear();
              selected = null;
            }
            running = !running;
          }),
          onStep: () => setState(_addTree),
          onReset: () => setState(() {
            running = false;
            trees.clear();
            selected = null;
          }),
          extra: [SimButton(icon: Icons.shuffle_rounded, label: 'New data', onTap: () => setState(_seed))],
        ),
        const SizedBox(height: 8),
        SimSlider(
          label: 'Trees',
          value: target.toDouble(),
          min: 1,
          max: 40,
          divisions: 39,
          format: (v) => v.round().toString(),
          onChanged: (v) => setState(() {
            target = v.round();
            if (trees.isNotEmpty) _regrow();
          }),
        ),
        SimSlider(
          label: 'Max depth',
          value: depth.toDouble(),
          min: 1,
          max: 8,
          divisions: 7,
          format: (v) => v.round().toString(),
          onChanged: (v) => setState(() {
            depth = v.round();
            if (trees.isNotEmpty) _regrow();
          }),
        ),
        Row(
          children: [
            const Text('Tap adds:', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            SegmentPicker<int>(
              items: [(0, 'Rose', AppColors.classes[0]), (1, 'Teal', AppColors.classes[1])],
              value: brush,
              onChanged: (v) => setState(() => brush = v),
            ),
          ],
        ),
        const SizedBox(height: 10),
        MetricRow([
          Metric('Trees grown', '${trees.length}', color: AppColors.ink),
          Metric('Train accuracy', trees.isEmpty ? '—' : '${(acc * 100).round()}%', color: AppColors.right),
        ]),
      ],
    );
  }
}

class _ForestPainter extends CustomPainter {
  final List<LabeledPoint> pts;
  final double Function(Offset) prob;
  final bool empty;
  final bool mini;
  _ForestPainter(this.pts, this.prob, this.empty, {this.mini = false});

  @override
  void paint(Canvas canvas, Size size) {
    if (empty) {
      canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.simBg);
    } else {
      // Nearest-cell colours keep the crisp axis-aligned look of trees.
      final n = mini ? 22 : 64;
      final cw = size.width / n, ch = size.height / n;
      for (var j = 0; j < n; j++) {
        for (var i = 0; i < n; i++) {
          final p = prob(Offset((i + 0.5) / n, 1 - (j + 0.5) / n));
          canvas.drawRect(
            Rect.fromLTWH(i * cw, j * ch, cw + 0.6, ch + 0.6),
            Paint()..color = classBlend(AppColors.classes[0], AppColors.classes[1], p, strength: mini ? 0.85 : 0.6),
          );
        }
      }
    }
    if (mini) return;
    paintGrid(canvas, size);
    final vp = PlotSpace(size);
    for (final q in pts) {
      paintGlowDot(canvas, vp.toPx(q.p), AppColors.classes[q.label], r: 5.5);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
