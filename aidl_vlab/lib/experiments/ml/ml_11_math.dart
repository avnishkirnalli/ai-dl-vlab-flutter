import 'dart:math' as math;

enum Ml11Dataset { moons, separable, overlap, circles }

enum Ml11Method { forest, ada, gradient }

typedef Ml11Random = double Function();

const ml11GridColumns = 26;
const ml11GridRows = 18;

class Ml11Point {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml11Point({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml11Sample {
  final int id;
  final List<double> features;
  final int label;

  const Ml11Sample({
    required this.id,
    required this.features,
    required this.label,
  });
}

class Ml11Split {
  final List<Ml11Point> train;
  final List<Ml11Point> test;

  const Ml11Split({required this.train, required this.test});
}

class Ml11PlotBounds {
  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;

  const Ml11PlotBounds({
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
  });
}

class Ml11TreeNode {
  final int depth;
  final int sampleCount;
  final List<int> classCounts;
  final double probability;
  final int? feature;
  final double? threshold;
  final double gain;
  final Ml11TreeNode? left;
  final Ml11TreeNode? right;

  const Ml11TreeNode({
    required this.depth,
    required this.sampleCount,
    required this.classCounts,
    required this.probability,
    this.feature,
    this.threshold,
    required this.gain,
    this.left,
    this.right,
  });

  bool get isLeaf => left == null || right == null;
}

class Ml11ForestLearner {
  final Ml11TreeNode tree;
  final int uniqueBootstrapSamples;
  final int outOfBagSamples;

  const Ml11ForestLearner({
    required this.tree,
    required this.uniqueBootstrapSamples,
    required this.outOfBagSamples,
  });
}

class Ml11Stump {
  final int feature;
  final double threshold;
  final int leftClass;
  final int rightClass;
  final double weight;
  final double weightedError;
  final List<double> weightsBefore;
  final List<double> weightsAfter;

  const Ml11Stump({
    required this.feature,
    required this.threshold,
    required this.leftClass,
    required this.rightClass,
    required this.weight,
    required this.weightedError,
    required this.weightsBefore,
    required this.weightsAfter,
  });
}

class Ml11RegressionSample {
  final int id;
  final List<double> features;
  final double target;

  const Ml11RegressionSample({
    required this.id,
    required this.features,
    required this.target,
  });
}

class Ml11RegressionTree {
  final double value;
  final int? feature;
  final double? threshold;
  final Ml11RegressionTree? left;
  final Ml11RegressionTree? right;

  const Ml11RegressionTree({
    required this.value,
    this.feature,
    this.threshold,
    this.left,
    this.right,
  });

  bool get isLeaf => left == null || right == null;
}

class Ml11GradientLearner {
  final Ml11RegressionTree tree;
  final double meanAbsoluteNegativeGradient;

  const Ml11GradientLearner({
    required this.tree,
    required this.meanAbsoluteNegativeGradient,
  });
}

class Ml11AccuracyPair {
  final double train;
  final double test;

  const Ml11AccuracyPair({required this.train, required this.test});
}

class Ml11CurvePoint {
  final int step;
  final Ml11AccuracyPair forest;
  final Ml11AccuracyPair ada;
  final Ml11AccuracyPair gradient;

  const Ml11CurvePoint({
    required this.step,
    required this.forest,
    required this.ada,
    required this.gradient,
  });

  Ml11AccuracyPair forMethod(Ml11Method method) => switch (method) {
    Ml11Method.forest => forest,
    Ml11Method.ada => ada,
    Ml11Method.gradient => gradient,
  };
}

class Ml11Run {
  final List<Ml11ForestLearner> forest;
  final List<Ml11Stump> ada;
  final List<Ml11GradientLearner> gradient;
  final double initialLogit;
  final int priorClass;
  final List<Ml11CurvePoint> curve;
  final String? adaStopReason;

  const Ml11Run({
    required this.forest,
    required this.ada,
    required this.gradient,
    required this.initialLogit,
    required this.priorClass,
    required this.curve,
    required this.adaStopReason,
  });
}

class Ml11BoundaryGrid {
  final Ml11Method method;
  final List<List<int>> values;

  const Ml11BoundaryGrid({required this.method, required this.values});
}

class Ml11Visualization {
  final List<Ml11BoundaryGrid> boundaries;
  final Ml11Sample? reference;
  final List<double> gradientResiduals;
  final Ml11PlotBounds bounds;

  const Ml11Visualization({
    required this.boundaries,
    required this.reference,
    required this.gradientResiduals,
    required this.bounds,
  });

  List<List<int>> boundaryFor(Ml11Method method) =>
      boundaries.firstWhere((grid) => grid.method == method).values;
}

class Ml11TopWeightedSample {
  final Ml11Sample sample;
  final double weight;

  const Ml11TopWeightedSample({required this.sample, required this.weight});
}

int _int32(int value) => value.toSigned(32);

int _imul(int first, int second) => _int32(first * second);

Ml11Random createMl11Random(int seed) {
  var state = seed.toUnsigned(32);
  return () {
    state = _int32(state + 0x6d2b79f5);
    var value = state;
    value = _imul(value ^ (state.toUnsigned(32) >> 15), value | 1);
    value = _int32(
      value ^ (value + _imul(value ^ (value.toUnsigned(32) >> 7), value | 61)),
    );
    return (value ^ (value.toUnsigned(32) >> 14)).toUnsigned(32) / 4294967296.0;
  };
}

Ml11Random _createNormalRandom(Ml11Random random) => () {
  final first = math.max(random(), 2.220446049250313e-16);
  final second = random();
  return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
};

String labelMl11Dataset(Ml11Dataset dataset) => switch (dataset) {
  Ml11Dataset.moons => 'Two moons',
  Ml11Dataset.separable => 'Separated blobs',
  Ml11Dataset.overlap => 'Overlapping blobs',
  Ml11Dataset.circles => 'Concentric circles',
};

List<Ml11Point> makeMl11Dataset({
  Ml11Dataset kind = Ml11Dataset.moons,
  int samplesPerClass = 36,
  double noise = 0.25,
  int seed = 512,
  Ml11Random? random,
}) {
  if (samplesPerClass < 2) {
    throw ArgumentError.value(
      samplesPerClass,
      'samplesPerClass',
      'Must be at least two.',
    );
  }
  if (!noise.isFinite || noise < 0) {
    throw ArgumentError.value(
      noise,
      'noise',
      'Must be finite and nonnegative.',
    );
  }

  final normal = _createNormalRandom(random ?? createMl11Random(seed));
  final points = <Ml11Point>[];
  for (var index = 0; index < samplesPerClass; index++) {
    final angle = 2 * math.pi * index / samplesPerClass;
    for (final label in [0, 1]) {
      late double x;
      late double y;
      if (kind == Ml11Dataset.moons) {
        final theta = math.pi * index / (samplesPerClass - 1);
        x = label == 0 ? math.cos(theta) : 1 - math.cos(theta);
        y = label == 0 ? math.sin(theta) : 0.5 - math.sin(theta);
      } else if (kind == Ml11Dataset.circles) {
        final radius = label == 0 ? 0.55 : 1.25;
        x = radius * math.cos(angle);
        y = radius * math.sin(angle);
      } else {
        final center = kind == Ml11Dataset.separable ? 1.05 : 0.62;
        x = (label == 0 ? -center : center) + normal() * noise;
        y = (label == 0 ? -0.2 : 0.2) + normal() * noise;
      }

      if (kind == Ml11Dataset.moons || kind == Ml11Dataset.circles) {
        x += normal() * noise;
        y += normal() * noise;
      }
      points.add(
        Ml11Point(
          id: label * samplesPerClass + index,
          x: x,
          y: y,
          label: label,
        ),
      );
    }
  }
  return points;
}

Ml11Split splitMl11Data(
  List<Ml11Point> points, {
  double testFraction = 0.25,
  int seed = 117,
}) {
  if (!testFraction.isFinite || testFraction <= 0 || testFraction >= 1) {
    throw ArgumentError.value(
      testFraction,
      'testFraction',
      'Must be between zero and one.',
    );
  }
  final random = createMl11Random(seed);
  final train = <Ml11Point>[];
  final test = <Ml11Point>[];
  final labels = points.map((point) => point.label).toSet().toList()..sort();
  for (final label in labels) {
    final group = points.where((point) => point.label == label).toList();
    for (var index = group.length - 1; index > 0; index--) {
      final swapIndex = (random() * (index + 1)).floor();
      final current = group[index];
      group[index] = group[swapIndex];
      group[swapIndex] = current;
    }
    final testCount = math.max(1, (group.length * testFraction).floor());
    test.addAll(group.take(testCount));
    train.addAll(group.skip(testCount));
  }
  return Ml11Split(train: train, test: test);
}

List<Ml11Sample> toMl11Samples(List<Ml11Point> points) => [
  for (final point in points)
    Ml11Sample(id: point.id, features: [point.x, point.y], label: point.label),
];

Ml11PlotBounds calculateMl11PlotBounds(List<Ml11Sample> samples) {
  if (samples.isEmpty) {
    throw ArgumentError.value(samples, 'samples', 'Must not be empty.');
  }
  final xs = samples.map((sample) => sample.features[0]).toList();
  final ys = samples.map((sample) => sample.features[1]).toList();
  final minX = xs.reduce(math.min);
  final maxX = xs.reduce(math.max);
  final minY = ys.reduce(math.min);
  final maxY = ys.reduce(math.max);
  final xPadding = math.max(0.3, (maxX - minX) * 0.1);
  final yPadding = math.max(0.3, (maxY - minY) * 0.1);
  return Ml11PlotBounds(
    xMin: minX - xPadding,
    xMax: maxX + xPadding,
    yMin: minY - yPadding,
    yMax: maxY + yPadding,
  );
}

double _gini(List<int> counts) {
  final total = counts[0] + counts[1];
  if (total == 0) return 0;
  final first = counts[0] / total;
  final second = counts[1] / total;
  return 1 - first * first - second * second;
}

Ml11TreeNode fitMl11ClassificationTree({
  required List<Ml11Sample> samples,
  required int maxDepth,
  required int featuresPerSplit,
  required Ml11Random random,
  int minSamplesLeaf = 2,
}) {
  if (maxDepth < 0 || featuresPerSplit < 1 || minSamplesLeaf < 1) {
    throw ArgumentError('Tree depth and leaf/feature limits are invalid.');
  }
  Ml11TreeNode grow(List<Ml11Sample> current, int depth) {
    final counts = [0, 0];
    for (final sample in current) {
      counts[sample.label]++;
    }
    final node = Ml11TreeNode(
      depth: depth,
      sampleCount: current.length,
      classCounts: counts,
      probability: current.isEmpty ? 0.5 : counts[1] / current.length,
      gain: 0,
    );
    if (depth >= maxDepth ||
        counts[0] == 0 ||
        counts[1] == 0 ||
        current.length < minSamplesLeaf * 2) {
      return node;
    }
    final featureIndices = List<int>.generate(
      current.first.features.length,
      (index) => index,
    );
    for (var index = featureIndices.length - 1; index > 0; index--) {
      final swapIndex = (random() * (index + 1)).floor();
      final currentFeature = featureIndices[index];
      featureIndices[index] = featureIndices[swapIndex];
      featureIndices[swapIndex] = currentFeature;
    }
    final selectedFeatures = featureIndices
        .take(math.max(1, math.min(featuresPerSplit, featureIndices.length)))
        .toList();
    final parentImpurity = _gini(counts);
    var bestGain = 0.0;
    int? bestFeature;
    double? bestThreshold;
    for (final feature in selectedFeatures) {
      final sorted = List<Ml11Sample>.of(current)
        ..sort((first, second) {
          final difference = first.features[feature].compareTo(
            second.features[feature],
          );
          return difference != 0 ? difference : first.id.compareTo(second.id);
        });
      final leftCounts = [0, 0];
      for (var index = 0; index < sorted.length - 1; index++) {
        leftCounts[sorted[index].label]++;
        final leftSize = index + 1;
        final rightSize = sorted.length - leftSize;
        if (leftSize < minSamplesLeaf || rightSize < minSamplesLeaf) continue;
        final currentValue = sorted[index].features[feature];
        final nextValue = sorted[index + 1].features[feature];
        if (currentValue == nextValue) continue;
        final rightCounts = [
          counts[0] - leftCounts[0],
          counts[1] - leftCounts[1],
        ];
        final gain =
            parentImpurity -
            (leftSize / sorted.length) * _gini(leftCounts) -
            (rightSize / sorted.length) * _gini(rightCounts);
        if (gain > bestGain + 1e-12) {
          bestGain = gain;
          bestFeature = feature;
          bestThreshold = currentValue + (nextValue - currentValue) / 2;
        }
      }
    }
    if (bestFeature == null || bestThreshold == null) return node;
    final left = current
        .where((sample) => sample.features[bestFeature!] <= bestThreshold!)
        .toList();
    final right = current
        .where((sample) => sample.features[bestFeature!] > bestThreshold!)
        .toList();
    if (left.length < minSamplesLeaf || right.length < minSamplesLeaf) {
      return node;
    }
    return Ml11TreeNode(
      depth: depth,
      sampleCount: current.length,
      classCounts: counts,
      probability: current.isEmpty ? 0.5 : counts[1] / current.length,
      feature: bestFeature,
      threshold: bestThreshold,
      gain: bestGain,
      left: grow(left, depth + 1),
      right: grow(right, depth + 1),
    );
  }

  return grow(samples, 0);
}

double predictMl11TreeProbability(Ml11TreeNode tree, List<double> features) {
  var current = tree;
  while (!current.isLeaf &&
      current.feature != null &&
      current.threshold != null) {
    current = features[current.feature!] <= current.threshold!
        ? current.left!
        : current.right!;
  }
  return current.probability;
}

int predictMl11TreeClass(Ml11TreeNode tree, List<double> features) =>
    predictMl11TreeProbability(tree, features) >= 0.5 ? 1 : 0;

class _WeightedStumpSplit {
  final int feature;
  final double threshold;
  final int leftClass;
  final int rightClass;

  const _WeightedStumpSplit({
    required this.feature,
    required this.threshold,
    required this.leftClass,
    required this.rightClass,
  });
}

Ml11Stump? _bestWeightedStump(List<Ml11Sample> samples, List<double> weights) {
  _WeightedStumpSplit? best;
  var bestError = double.infinity;
  for (final feature in [0, 1]) {
    final sorted = List<Ml11Sample>.of(samples)
      ..sort((first, second) {
        final difference = first.features[feature].compareTo(
          second.features[feature],
        );
        return difference != 0 ? difference : first.id.compareTo(second.id);
      });
    for (var index = 0; index < sorted.length - 1; index++) {
      final current = sorted[index].features[feature];
      final next = sorted[index + 1].features[feature];
      if (current == next) continue;
      final threshold = current + (next - current) / 2;
      for (final directions in const [
        (leftClass: 0, rightClass: 1),
        (leftClass: 1, rightClass: 0),
      ]) {
        var error = 0.0;
        for (var sampleIndex = 0; sampleIndex < samples.length; sampleIndex++) {
          final sample = samples[sampleIndex];
          final predicted = sample.features[feature] <= threshold
              ? directions.leftClass
              : directions.rightClass;
          if (predicted != sample.label) error += weights[sampleIndex];
        }
        if (error < bestError) {
          bestError = error;
          best = _WeightedStumpSplit(
            feature: feature,
            threshold: threshold,
            leftClass: directions.leftClass,
            rightClass: directions.rightClass,
          );
        }
      }
    }
  }
  if (best == null) return null;
  return Ml11Stump(
    feature: best.feature,
    threshold: best.threshold,
    leftClass: best.leftClass,
    rightClass: best.rightClass,
    weight: 0,
    weightedError: bestError,
    weightsBefore: const [],
    weightsAfter: const [],
  );
}

int predictMl11Stump(Ml11Stump stump, List<double> features) =>
    features[stump.feature] <= stump.threshold
    ? stump.leftClass
    : stump.rightClass;

class _RawRegressionTree {
  final double value;
  final int? feature;
  final double? threshold;
  final _RawRegressionTree? left;
  final _RawRegressionTree? right;

  const _RawRegressionTree({
    required this.value,
    this.feature,
    this.threshold,
    this.left,
    this.right,
  });
}

_RawRegressionTree _fitRegressionTree(
  List<Ml11RegressionSample> samples,
  int maxDepth, [
  int minLeaf = 4,
]) {
  _RawRegressionTree grow(List<Ml11RegressionSample> current, int depth) {
    final sum = current.fold<double>(
      0,
      (total, sample) => total + sample.target,
    );
    final squareSum = current.fold<double>(
      0,
      (total, sample) => total + sample.target * sample.target,
    );
    final node = _RawRegressionTree(value: sum / current.length);
    if (depth >= maxDepth || current.length < minLeaf * 2) return node;
    final parentError = math
        .max(0, squareSum - (sum * sum) / current.length)
        .toDouble();
    var bestGain = 0.0;
    int? bestFeature;
    double? bestThreshold;

    for (final feature in [0, 1]) {
      final sorted = List<Ml11RegressionSample>.of(current)
        ..sort((first, second) {
          final difference = first.features[feature].compareTo(
            second.features[feature],
          );
          return difference != 0 ? difference : first.id.compareTo(second.id);
        });
      var leftSum = 0.0;
      var leftSquare = 0.0;
      for (var index = 0; index < sorted.length - 1; index++) {
        final target = sorted[index].target;
        leftSum += target;
        leftSquare += target * target;
        final leftSize = index + 1;
        final rightSize = sorted.length - leftSize;
        if (leftSize < minLeaf || rightSize < minLeaf) continue;
        final currentValue = sorted[index].features[feature];
        final nextValue = sorted[index + 1].features[feature];
        if (currentValue == nextValue) continue;
        final rightSum = sum - leftSum;
        final rightSquare = squareSum - leftSquare;
        final residualError =
            math
                .max(0, leftSquare - (leftSum * leftSum) / leftSize)
                .toDouble() +
            math
                .max(0, rightSquare - (rightSum * rightSum) / rightSize)
                .toDouble();
        final gain = parentError - residualError;
        if (gain > bestGain + 1e-12) {
          bestGain = gain;
          bestFeature = feature;
          bestThreshold = currentValue + (nextValue - currentValue) / 2;
        }
      }
    }
    if (bestFeature == null || bestThreshold == null) return node;
    final left = current
        .where((sample) => sample.features[bestFeature!] <= bestThreshold!)
        .toList();
    final right = current
        .where((sample) => sample.features[bestFeature!] > bestThreshold!)
        .toList();
    return _RawRegressionTree(
      value: node.value,
      feature: bestFeature,
      threshold: bestThreshold,
      left: grow(left, depth + 1),
      right: grow(right, depth + 1),
    );
  }

  return grow(samples, 0);
}

Ml11RegressionTree _exposeRegressionTree(_RawRegressionTree tree) =>
    Ml11RegressionTree(
      value: tree.value,
      feature: tree.feature,
      threshold: tree.threshold,
      left: tree.left == null ? null : _exposeRegressionTree(tree.left!),
      right: tree.right == null ? null : _exposeRegressionTree(tree.right!),
    );

double predictMl11RegressionTree(
  Ml11RegressionTree tree,
  List<double> features,
) {
  var current = tree;
  while (!current.isLeaf &&
      current.feature != null &&
      current.threshold != null) {
    current = features[current.feature!] <= current.threshold!
        ? current.left!
        : current.right!;
  }
  return current.value;
}

double ml11Sigmoid(double value) => 1 / (1 + math.exp(-value.clamp(-30, 30)));

double predictMl11ForestProbability(
  List<Ml11ForestLearner> learners,
  List<double> features,
  int step,
  int priorClass,
) {
  final activeCount = math.min(step, learners.length);
  if (activeCount == 0) return priorClass.toDouble();
  var sum = 0.0;
  for (var index = 0; index < activeCount; index++) {
    sum += predictMl11TreeProbability(learners[index].tree, features);
  }
  return sum / activeCount;
}

int predictMl11AdaClass(
  List<Ml11Stump> learners,
  List<double> features,
  int step,
  int priorClass,
) {
  var vote = 0.0;
  for (var index = 0; index < math.min(step, learners.length); index++) {
    vote +=
        learners[index].weight *
        (predictMl11Stump(learners[index], features) == 1 ? 1 : -1);
  }
  if (vote > 1e-12) return 1;
  if (vote < -1e-12) return 0;
  return priorClass;
}

double predictMl11GradientProbability(
  List<Ml11GradientLearner> learners,
  List<double> features,
  int step,
  double learningRate,
  double initialLogit,
) {
  var score = initialLogit;
  for (var index = 0; index < math.min(step, learners.length); index++) {
    score +=
        learningRate *
        predictMl11RegressionTree(learners[index].tree, features);
  }
  return ml11Sigmoid(score);
}

int predictMl11Class(
  Ml11Run run,
  Ml11Method method,
  List<double> features,
  int step,
  double learningRate,
) {
  if (method == Ml11Method.forest) {
    return predictMl11ForestProbability(
              run.forest,
              features,
              step,
              run.priorClass,
            ) >=
            0.5
        ? 1
        : 0;
  }
  if (method == Ml11Method.ada) {
    return predictMl11AdaClass(run.ada, features, step, run.priorClass);
  }
  return predictMl11GradientProbability(
            run.gradient,
            features,
            step,
            learningRate,
            run.initialLogit,
          ) >=
          0.5
      ? 1
      : 0;
}

double calculateMl11Accuracy(
  Ml11Run run,
  Ml11Method method,
  List<Ml11Sample> samples,
  int step,
  double learningRate,
) {
  if (samples.isEmpty) return 0;
  final correct = samples.where((sample) {
    return predictMl11Class(run, method, sample.features, step, learningRate) ==
        sample.label;
  }).length;
  return correct / samples.length;
}

Ml11Run buildMl11Ensembles({
  required List<Ml11Sample> train,
  required List<Ml11Sample> test,
  int count = 12,
  int depth = 2,
  double learningRate = 0.2,
  int datasetSeed = 0,
}) {
  if (train.isEmpty) {
    throw ArgumentError.value(train, 'train', 'Must not be empty.');
  }
  if (count < 1 || count > 30 || depth < 1 || depth > 4) {
    throw ArgumentError(
      'Learner count or tree depth is outside its supported range.',
    );
  }
  if (!learningRate.isFinite || learningRate <= 0) {
    throw ArgumentError.value(
      learningRate,
      'learningRate',
      'Must be finite and positive.',
    );
  }

  final forest = <Ml11ForestLearner>[];
  final ada = <Ml11Stump>[];
  final gradient = <Ml11GradientLearner>[];
  final positive = train.where((sample) => sample.label == 1).length;
  final negative = train.length - positive;
  final initialLogit = math.log((positive + 0.5) / (negative + 0.5));
  final priorClass = positive >= negative ? 1 : 0;
  var weights = List<double>.filled(train.length, 1 / train.length);
  final gradientScores = List<double>.filled(train.length, initialLogit);
  String? adaStopReason;

  for (var estimator = 0; estimator < count; estimator++) {
    final random = createMl11Random(1150 + datasetSeed * 1009 + estimator * 43);
    final bootstrapSamples = List<Ml11Sample>.generate(train.length, (_) {
      final index = (random() * train.length).floor();
      return train[index];
    });
    final uniqueIds = bootstrapSamples.map((sample) => sample.id).toSet();
    forest.add(
      Ml11ForestLearner(
        tree: fitMl11ClassificationTree(
          samples: bootstrapSamples,
          maxDepth: depth,
          featuresPerSplit: 1,
          random: random,
          minSamplesLeaf: 2,
        ),
        uniqueBootstrapSamples: uniqueIds.length,
        outOfBagSamples: train.length - uniqueIds.length,
      ),
    );

    if (adaStopReason == null) {
      final candidate = _bestWeightedStump(train, weights);
      if (candidate == null) {
        adaStopReason =
            'No valid split was available for another weak learner.';
      } else {
        var error = 0.0;
        for (var index = 0; index < train.length; index++) {
          if (predictMl11Stump(candidate, train[index].features) !=
              train[index].label) {
            error += weights[index];
          }
        }
        if (error >= 0.5 - 1e-10) {
          adaStopReason = 'The best stump reached chance-level weighted error (50%), so boosting stopped safely.';
        } else {
          final weightsBefore = List<double>.of(weights);
          final boundedError = math.max(1e-8, error);
          final learnerWeight =
              0.5 * math.log((1 - boundedError) / boundedError);
          final provisional = Ml11Stump(
            feature: candidate.feature,
            threshold: candidate.threshold,
            leftClass: candidate.leftClass,
            rightClass: candidate.rightClass,
            weight: learnerWeight,
            weightedError: error,
            weightsBefore: weightsBefore,
            weightsAfter: const [],
          );
          var totalWeight = 0.0;
          weights = [
            for (var index = 0; index < train.length; index++)
              () {
                final sample = train[index];
                final actualSign = sample.label == 1 ? 1 : -1;
                final predictedSign =
                    predictMl11Stump(provisional, sample.features) == 1
                    ? 1
                    : -1;
                final next =
                    weights[index] *
                    math.exp(-learnerWeight * actualSign * predictedSign);
                totalWeight += next;
                return next;
              }(),
          ];
          if (totalWeight > 0 && totalWeight.isFinite) {
            weights = weights.map((weight) => weight / totalWeight).toList();
          } else {
            weights = List<double>.filled(train.length, 1 / train.length);
          }
          ada.add(
            Ml11Stump(
              feature: provisional.feature,
              threshold: provisional.threshold,
              leftClass: provisional.leftClass,
              rightClass: provisional.rightClass,
              weight: provisional.weight,
              weightedError: provisional.weightedError,
              weightsBefore: provisional.weightsBefore,
              weightsAfter: List<double>.of(weights),
            ),
          );
          if (error <= 1e-8) {
            adaStopReason = 'A stump classified every training sample correctly; the perfect learner is retained and boosting stops.';
          }
        }
      }
    }

    final residualSamples = [
      for (var index = 0; index < train.length; index++)
        Ml11RegressionSample(
          id: train[index].id,
          features: train[index].features,
          target: train[index].label - ml11Sigmoid(gradientScores[index]),
        ),
    ];
    final meanAbsoluteNegativeGradient =
        residualSamples.fold<double>(
          0,
          (total, sample) => total + sample.target.abs(),
        ) /
        residualSamples.length;
    final rawTree = _fitRegressionTree(residualSamples, depth);
    final regressionTree = _exposeRegressionTree(rawTree);
    gradient.add(
      Ml11GradientLearner(
        tree: regressionTree,
        meanAbsoluteNegativeGradient: meanAbsoluteNegativeGradient,
      ),
    );
    for (var index = 0; index < train.length; index++) {
      gradientScores[index] +=
          learningRate *
          predictMl11RegressionTree(regressionTree, train[index].features);
    }
  }

  final runWithoutCurve = Ml11Run(
    forest: forest,
    ada: ada,
    gradient: gradient,
    initialLogit: initialLogit,
    priorClass: priorClass,
    curve: const [],
    adaStopReason: adaStopReason,
  );
  final curve = <Ml11CurvePoint>[];
  for (var step = 0; step <= count; step++) {
    curve.add(
      Ml11CurvePoint(
        step: step,
        forest: Ml11AccuracyPair(
          train: calculateMl11Accuracy(
            runWithoutCurve,
            Ml11Method.forest,
            train,
            step,
            learningRate,
          ),
          test: calculateMl11Accuracy(
            runWithoutCurve,
            Ml11Method.forest,
            test,
            step,
            learningRate,
          ),
        ),
        ada: Ml11AccuracyPair(
          train: calculateMl11Accuracy(
            runWithoutCurve,
            Ml11Method.ada,
            train,
            step,
            learningRate,
          ),
          test: calculateMl11Accuracy(
            runWithoutCurve,
            Ml11Method.ada,
            test,
            step,
            learningRate,
          ),
        ),
        gradient: Ml11AccuracyPair(
          train: calculateMl11Accuracy(
            runWithoutCurve,
            Ml11Method.gradient,
            train,
            step,
            learningRate,
          ),
          test: calculateMl11Accuracy(
            runWithoutCurve,
            Ml11Method.gradient,
            test,
            step,
            learningRate,
          ),
        ),
      ),
    );
  }
  return Ml11Run(
    forest: forest,
    ada: ada,
    gradient: gradient,
    initialLogit: initialLogit,
    priorClass: priorClass,
    curve: curve,
    adaStopReason: adaStopReason,
  );
}

Ml11Visualization calculateMl11Visualization({
  required Ml11Run run,
  required List<Ml11Sample> train,
  required List<Ml11Sample> test,
  required int step,
  required double learningRate,
}) {
  final samples = [...train, ...test];
  final bounds = calculateMl11PlotBounds(samples);
  final reference = test.isEmpty ? null : test.first;
  final boundaries = <Ml11BoundaryGrid>[];
  for (final method in Ml11Method.values) {
    final values = List<List<int>>.generate(ml11GridRows, (row) {
      return List<int>.generate(ml11GridColumns, (column) {
        final x =
            bounds.xMin +
            ((column + 0.5) / ml11GridColumns) * (bounds.xMax - bounds.xMin);
        final y =
            bounds.yMax -
            ((row + 0.5) / ml11GridRows) * (bounds.yMax - bounds.yMin);
        return predictMl11Class(run, method, [x, y], step, learningRate);
      });
    });
    boundaries.add(Ml11BoundaryGrid(method: method, values: values));
  }
  final residuals = reference == null
      ? <double>[]
      : List<double>.generate(step + 1, (currentStep) {
          final probability = predictMl11GradientProbability(
            run.gradient,
            reference.features,
            currentStep,
            learningRate,
            run.initialLogit,
          );
          return reference.label - probability;
        });
  return Ml11Visualization(
    boundaries: boundaries,
    reference: reference,
    gradientResiduals: residuals,
    bounds: bounds,
  );
}

List<Ml11TreeVote> calculateMl11ForestVotes(
  Ml11Run run,
  Ml11Sample reference,
  int step,
) => [
  for (final learner in run.forest.take(step))
    () {
      final probability = predictMl11TreeProbability(
        learner.tree,
        reference.features,
      );
      return Ml11TreeVote(
        probability: probability,
        prediction: probability >= 0.5 ? 1 : 0,
      );
    }(),
];

class Ml11TreeVote {
  final double probability;
  final int prediction;

  const Ml11TreeVote({required this.probability, required this.prediction});
}

List<double> calculateMl11AdaWeights(
  List<Ml11Sample> train,
  List<Ml11Stump> learners,
  int step,
) {
  final activeCount = math.min(step, learners.length);
  return activeCount > 0
      ? learners[activeCount - 1].weightsAfter
      : List<double>.filled(train.length, 1 / train.length);
}

List<Ml11TopWeightedSample> calculateMl11TopWeightedSamples(
  List<Ml11Sample> train,
  List<double> weights, {
  int limit = 5,
}) {
  if (train.length != weights.length) {
    throw ArgumentError('Every training sample must have one weight.');
  }
  final indexed =
      [
        for (var index = 0; index < train.length; index++)
          (sample: train[index], weight: weights[index], index: index),
      ]..sort((first, second) {
        final byWeight = second.weight.compareTo(first.weight);
        return byWeight != 0 ? byWeight : first.index.compareTo(second.index);
      });
  return [
    for (final entry in indexed.take(limit))
      Ml11TopWeightedSample(sample: entry.sample, weight: entry.weight),
  ];
}

double calculateMl11GradientCorrection({
  required Ml11Run run,
  required Ml11Sample reference,
  required int step,
  required double learningRate,
}) {
  if (step < 1 || step > run.gradient.length) return 0;
  return learningRate *
      predictMl11RegressionTree(
        run.gradient[step - 1].tree,
        reference.features,
      );
}

String formatMl11Percent(double value) =>
    '${(value * 100).toStringAsFixed(1)}%';

String labelMl11Method(Ml11Method method) => switch (method) {
  Ml11Method.forest => 'Random Forest',
  Ml11Method.ada => 'AdaBoost',
  Ml11Method.gradient => 'Gradient Boosting',
};

String colorMl11MethodKey(Ml11Method method) => switch (method) {
  Ml11Method.forest => 'forest',
  Ml11Method.ada => 'ada',
  Ml11Method.gradient => 'gradient',
};
