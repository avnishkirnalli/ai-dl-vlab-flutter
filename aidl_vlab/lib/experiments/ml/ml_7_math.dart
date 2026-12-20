import 'dart:math' as math;

enum Ml7Method { statistical, isolation }

typedef Ml7Random = double Function();

class Ml7Point {
  final int id;
  final double x;
  final double y;
  final bool anomaly;

  const Ml7Point({
    required this.id,
    required this.x,
    required this.y,
    required this.anomaly,
  });
}

class Ml7IsolationNode {
  final int sampleCount;
  final int? feature;
  final double? splitValue;
  final Ml7IsolationNode? left;
  final Ml7IsolationNode? right;

  const Ml7IsolationNode({
    required this.sampleCount,
    this.feature,
    this.splitValue,
    this.left,
    this.right,
  });
}

class Ml7ScoredPoint extends Ml7Point {
  final double score;
  final bool detected;

  const Ml7ScoredPoint({
    required super.id,
    required super.x,
    required super.y,
    required super.anomaly,
    required this.score,
    required this.detected,
  });
}

class Ml7Rates {
  final int truePositive;
  final int falsePositive;
  final int falseNegative;
  final double precision;
  final double recall;

  const Ml7Rates({
    required this.truePositive,
    required this.falsePositive,
    required this.falseNegative,
    required this.precision,
    required this.recall,
  });
}

Ml7Random createMl7Random(int seed) {
  var state = seed & 0xffffffff;

  int imul(int first, int second) => (first * second) & 0xffffffff;

  return () {
    state = (state + 0x6d2b79f5) & 0xffffffff;
    var value = state;
    value = imul(value ^ (value >> 15), value | 1);
    value ^= (value + imul(value ^ (value >> 7), value | 61)) & 0xffffffff;
    return ((value ^ (value >> 14)) & 0xffffffff) / 4294967296.0;
  };
}

Ml7Random createMl7NormalRandom(Ml7Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml7Point> makeMl7Data({
  double contamination = 10,
  int version = 0,
  Ml7Random? random,
}) {
  const sampleCount = 80;
  final nextRandom = random ?? createMl7Random(771 + version * 7919);
  final normalRandom = createMl7NormalRandom(nextRandom);
  final anomalyCount = math.max(2, (sampleCount * contamination / 100).round());
  final normalCount = sampleCount - anomalyCount;
  final points = <Ml7Point>[];

  for (var index = 0; index < normalCount; index++) {
    final cluster = index.isEven ? -0.85 : 0.85;
    points.add(
      Ml7Point(
        id: points.length,
        x: cluster + normalRandom() * 0.48,
        y: (cluster < 0 ? -0.45 : 0.45) + normalRandom() * 0.5,
        anomaly: false,
      ),
    );
  }
  for (var index = 0; index < anomalyCount; index++) {
    final angle = nextRandom() * math.pi * 2;
    final radius = 2.65 + nextRandom() * 1.1;
    points.add(
      Ml7Point(
        id: points.length,
        x: math.cos(angle) * radius,
        y: math.sin(angle) * radius,
        anomaly: true,
      ),
    );
  }
  return points;
}

List<Ml7Point> addMl7ManualAnomaly(
  List<Ml7Point> points, {
  required double x,
  required double y,
}) {
  return [...points, Ml7Point(id: points.length, x: x, y: y, anomaly: true)];
}

List<Ml7Point> _shuffleMl7(List<Ml7Point> points, Ml7Random random) {
  final shuffled = List<Ml7Point>.of(points);
  for (var index = shuffled.length - 1; index > 0; index--) {
    final other = (random() * (index + 1)).floor();
    final current = shuffled[index];
    shuffled[index] = shuffled[other];
    shuffled[other] = current;
  }
  return shuffled;
}

Ml7IsolationNode fitMl7IsolationTree(
  List<Ml7Point> samples,
  Ml7Random random,
  int maximumDepth, {
  int depth = 0,
}) {
  final leaf = Ml7IsolationNode(sampleCount: samples.length);
  if (depth >= maximumDepth || samples.length <= 1) return leaf;

  for (var attempt = 0; attempt < 8; attempt++) {
    final feature = (random() * 2).floor();
    final values = [
      for (final sample in samples) feature == 0 ? sample.x : sample.y,
    ];
    final minimum = values.reduce(math.min);
    final maximum = values.reduce(math.max);
    if (maximum - minimum < 1e-12) continue;

    final splitValue = minimum + random() * (maximum - minimum);
    final leftSamples = samples
        .where((sample) => (feature == 0 ? sample.x : sample.y) < splitValue)
        .toList();
    final rightSamples = samples
        .where((sample) => (feature == 0 ? sample.x : sample.y) >= splitValue)
        .toList();
    if (leftSamples.isEmpty || rightSamples.isEmpty) continue;

    return Ml7IsolationNode(
      sampleCount: samples.length,
      feature: feature,
      splitValue: splitValue,
      left: fitMl7IsolationTree(
        leftSamples,
        random,
        maximumDepth,
        depth: depth + 1,
      ),
      right: fitMl7IsolationTree(
        rightSamples,
        random,
        maximumDepth,
        depth: depth + 1,
      ),
    );
  }
  return leaf;
}

double averageMl7UnsuccessfulSearchLength(int sampleCount) {
  if (sampleCount <= 1) return 0;
  if (sampleCount == 2) return 1;
  var harmonic = 0.0;
  for (var value = 1; value < sampleCount; value++) {
    harmonic += 1 / value;
  }
  return 2 * harmonic - (2 * (sampleCount - 1)) / sampleCount;
}

double ml7PathLength(Ml7IsolationNode tree, Ml7Point point, {int depth = 0}) {
  if (tree.feature == null ||
      tree.splitValue == null ||
      tree.left == null ||
      tree.right == null) {
    return depth + averageMl7UnsuccessfulSearchLength(tree.sampleCount);
  }
  final value = tree.feature == 0 ? point.x : point.y;
  return ml7PathLength(
    value < tree.splitValue! ? tree.left! : tree.right!,
    point,
    depth: depth + 1,
  );
}

List<double> calculateMl7IsolationScores(
  List<Ml7Point> points, {
  int version = 0,
  int treeCount = 48,
  int subsampleSize = 32,
}) {
  if (points.isEmpty) return [];
  if (treeCount < 1 || subsampleSize < 1) {
    throw ArgumentError('Tree count and subsample size must be positive.');
  }
  final sampleSize = math.min(subsampleSize, points.length).toInt();
  final maximumDepth = math.log(math.max(2, sampleSize)) / math.ln2;
  final depthLimit = maximumDepth.ceil();
  final trees = [
    for (var index = 0; index < treeCount; index++)
      () {
        final random = createMl7Random(1907 + version * 7919 + index * 101);
        final subset = _shuffleMl7(points, random).take(sampleSize).toList();
        return fitMl7IsolationTree(subset, random, depthLimit);
      }(),
  ];
  final normalization = averageMl7UnsuccessfulSearchLength(sampleSize);

  return [
    for (final point in points)
      () {
        final averagePath =
            trees.fold<double>(
              0,
              (sum, tree) => sum + ml7PathLength(tree, point),
            ) /
            trees.length;
        return normalization <= 0
            ? 0.5
            : math.pow(2, -averagePath / normalization).toDouble();
      }(),
  ];
}

double _medianMl7(List<double> values) {
  if (values.isEmpty) return 0;
  final ordered = List<double>.of(values)..sort();
  final middle = ordered.length ~/ 2;
  return ordered.length.isEven
      ? (ordered[middle - 1] + ordered[middle]) / 2
      : ordered[middle];
}

List<double> calculateMl7StatisticalScores(List<Ml7Point> points) {
  if (points.isEmpty) return [];
  final centers = [
    _medianMl7(points.map((point) => point.x).toList()),
    _medianMl7(points.map((point) => point.y).toList()),
  ];
  final scales = [
    for (var feature = 0; feature < 2; feature++)
      () {
        final values = [
          for (final point in points)
            (feature == 0 ? point.x : point.y) - centers[feature],
        ];
        final mad = _medianMl7(values.map((value) => value.abs()).toList());
        if (mad > 1e-12) return 1.4826 * mad;
        final mean =
            values.fold<double>(0, (sum, value) => sum + value) /
            math.max(1, points.length);
        final deviation = math.sqrt(
          values.fold<double>(
                0,
                (sum, value) =>
                    sum +
                    (value + centers[feature] - mean) *
                        (value + centers[feature] - mean),
              ) /
              math.max(1, points.length),
        );
        return deviation == 0 ? 1.0 : deviation;
      }(),
  ];
  return [
    for (final point in points)
      math
          .max(
            ((point.x - centers[0]) / scales[0]).abs(),
            ((point.y - centers[1]) / scales[1]).abs(),
          )
          .toDouble(),
  ];
}

List<Ml7ScoredPoint> evaluateMl7Points(
  List<Ml7Point> points,
  List<double> scores,
  Ml7Method method,
  double contamination,
  double threshold,
) {
  if (points.length != scores.length) {
    throw ArgumentError('Every point must have one anomaly score.');
  }
  final detectedIds = <int>{};
  if (method == Ml7Method.isolation) {
    final count = math
        .max(
          1,
          math.min(
            points.length,
            (points.length * contamination / 100).round(),
          ),
        )
        .toInt();
    final ranked = List<Ml7Point>.of(points)
      ..sort((first, second) {
        final byScore = scores[second.id].compareTo(scores[first.id]);
        return byScore != 0 ? byScore : first.id.compareTo(second.id);
      });
    detectedIds.addAll(ranked.take(count).map((point) => point.id));
  } else {
    for (final point in points) {
      if (scores[point.id] >= threshold) detectedIds.add(point.id);
    }
  }

  return [
    for (final point in points)
      Ml7ScoredPoint(
        id: point.id,
        x: point.x,
        y: point.y,
        anomaly: point.anomaly,
        score: scores[point.id],
        detected: detectedIds.contains(point.id),
      ),
  ];
}

Ml7Rates calculateMl7Rates(List<Ml7ScoredPoint> points) {
  var truePositive = 0;
  var falsePositive = 0;
  var falseNegative = 0;
  for (final point in points) {
    if (point.anomaly && point.detected) truePositive++;
    if (!point.anomaly && point.detected) falsePositive++;
    if (point.anomaly && !point.detected) falseNegative++;
  }
  double safeDivide(int numerator, int denominator) =>
      denominator == 0 ? 0 : numerator / denominator;
  return Ml7Rates(
    truePositive: truePositive,
    falsePositive: falsePositive,
    falseNegative: falseNegative,
    precision: safeDivide(truePositive, truePositive + falsePositive),
    recall: safeDivide(truePositive, truePositive + falseNegative),
  );
}

List<Ml7ScoredPoint> highestMl7Scores(
  List<Ml7ScoredPoint> points, {
  int count = 7,
}) {
  final ranked = List<Ml7ScoredPoint>.of(points)
    ..sort((first, second) {
      final byScore = second.score.compareTo(first.score);
      return byScore != 0 ? byScore : first.id.compareTo(second.id);
    });
  return ranked.take(count).toList();
}

Ml7Point? mapMl7PlotTap({
  required double dx,
  required double dy,
  required double width,
  required double height,
  required int id,
}) {
  const plotLeft = 30.0;
  const plotTop = 16.0;
  const plotWidth = 320.0;
  const plotHeight = 224.0;
  const domainMin = -4.4;
  const domainMax = 4.4;
  final svgX = dx / width * 380;
  final svgY = dy / height * 270;
  if (svgX < plotLeft ||
      svgX > plotLeft + plotWidth ||
      svgY < plotTop ||
      svgY > plotTop + plotHeight) {
    return null;
  }
  return Ml7Point(
    id: id,
    x: domainMin + ((svgX - plotLeft) / plotWidth) * (domainMax - domainMin),
    y: domainMax - ((svgY - plotTop) / plotHeight) * (domainMax - domainMin),
    anomaly: true,
  );
}

String formatMl7Percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
