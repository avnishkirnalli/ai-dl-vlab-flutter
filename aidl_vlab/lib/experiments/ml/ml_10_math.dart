import 'dart:math' as math;

enum Ml10FeatureDataset { moons }

typedef Ml10Random = double Function();

const ml10FeatureNames = ['x1', 'x2', 'x1 × x2', 'radius'];
const ml10PlotXMin = -2.5;
const ml10PlotXMax = 2.8;
const ml10PlotYMin = -2.0;
const ml10PlotYMax = 2.2;

class Ml10Point {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml10Point({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml10FeatureSample {
  final int id;
  final List<double> features;
  final int label;

  const Ml10FeatureSample({
    required this.id,
    required this.features,
    required this.label,
  });
}

class Ml10Split {
  final List<Ml10Point> train;
  final List<Ml10Point> test;

  const Ml10Split({required this.train, required this.test});
}

class Ml10TreeNode {
  final int depth;
  final int sampleCount;
  final List<int> classCounts;
  final double probability;
  final int? feature;
  final double? threshold;
  final double gain;
  final Ml10TreeNode? left;
  final Ml10TreeNode? right;

  const Ml10TreeNode({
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

class Ml10ErrorPoint {
  final int trees;
  final double test;
  final double? oob;

  const Ml10ErrorPoint({
    required this.trees,
    required this.test,
    required this.oob,
  });
}

class Ml10Forest {
  final List<Ml10TreeNode> trees;
  final List<Ml10ErrorPoint> curve;
  final List<double> importance;
  final List<List<int>> oobVotes;

  const Ml10Forest({
    required this.trees,
    required this.curve,
    required this.importance,
    required this.oobVotes,
  });
}

class Ml10TreeNodePosition {
  final Ml10TreeNode node;
  final double x;
  final double y;
  final String key;

  const Ml10TreeNodePosition({
    required this.node,
    required this.x,
    required this.y,
    required this.key,
  });
}

class Ml10TreeEdge {
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final String key;

  const Ml10TreeEdge({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.key,
  });
}

class Ml10TreeLayout {
  final double width;
  final double height;
  final List<Ml10TreeNodePosition> nodes;
  final List<Ml10TreeEdge> edges;

  const Ml10TreeLayout({
    required this.width,
    required this.height,
    required this.nodes,
    required this.edges,
  });
}

class Ml10BoundaryCell {
  final int index;
  final double x;
  final double y;
  final double probability;

  const Ml10BoundaryCell({
    required this.index,
    required this.x,
    required this.y,
    required this.probability,
  });
}

int _int32(int value) => value.toSigned(32);

int _imul(int first, int second) => _int32(first * second);

Ml10Random createMl10Random(int seed) {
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

Ml10Random createMl10NormalRandom(Ml10Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml10Point> makeMl10Dataset({
  int samplesPerClass = 55,
  double noise = 0.25,
  int seed = 411,
  Ml10Random? random,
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

  final normal = createMl10NormalRandom(random ?? createMl10Random(seed));
  final points = <Ml10Point>[];
  for (var index = 0; index < samplesPerClass; index++) {
    final theta = math.pi * index / (samplesPerClass - 1);
    for (final label in [0, 1]) {
      var x = label == 0 ? math.cos(theta) : 1 - math.cos(theta);
      var y = label == 0 ? math.sin(theta) : 0.5 - math.sin(theta);
      x += normal() * noise;
      y += normal() * noise;
      points.add(
        Ml10Point(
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

Ml10Split splitMl10Data(
  List<Ml10Point> points, {
  double testFraction = 0.25,
  int seed = 602,
}) {
  if (!testFraction.isFinite || testFraction <= 0 || testFraction >= 1) {
    throw ArgumentError.value(
      testFraction,
      'testFraction',
      'Must be between zero and one.',
    );
  }
  final random = createMl10Random(seed);
  final train = <Ml10Point>[];
  final test = <Ml10Point>[];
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

  return Ml10Split(train: train, test: test);
}

List<double> ml10FeatureValues(double x, double y) => [
  x,
  y,
  x * y,
  math.sqrt(x * x + y * y),
];

List<Ml10FeatureSample> toMl10FeatureSamples(List<Ml10Point> points) => [
  for (final point in points)
    Ml10FeatureSample(
      id: point.id,
      features: ml10FeatureValues(point.x, point.y),
      label: point.label,
    ),
];

double _ml10Gini(List<int> counts) {
  final total = counts[0] + counts[1];
  if (total == 0) return 0;
  final first = counts[0] / total;
  final second = counts[1] / total;
  return 1 - first * first - second * second;
}

Ml10TreeNode fitMl10ClassificationTree({
  required List<Ml10FeatureSample> samples,
  required int maxDepth,
  required int featuresPerSplit,
  required Ml10Random random,
  int minSamplesLeaf = 2,
}) {
  if (maxDepth < 0) {
    throw ArgumentError.value(maxDepth, 'maxDepth', 'Must not be negative.');
  }
  if (featuresPerSplit < 1) {
    throw ArgumentError.value(
      featuresPerSplit,
      'featuresPerSplit',
      'Must be at least one.',
    );
  }
  if (minSamplesLeaf < 1) {
    throw ArgumentError.value(
      minSamplesLeaf,
      'minSamplesLeaf',
      'Must be at least one.',
    );
  }
  if (samples.any((sample) => sample.label != 0 && sample.label != 1)) {
    throw ArgumentError('Classification labels must be zero or one.');
  }

  Ml10TreeNode grow(List<Ml10FeatureSample> current, int depth) {
    final counts = [0, 0];
    for (final sample in current) {
      counts[sample.label]++;
    }

    final node = Ml10TreeNode(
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
    final parentImpurity = _ml10Gini(counts);
    var bestGain = 0.0;
    int? bestFeature;
    double? bestThreshold;

    for (final feature in selectedFeatures) {
      final sorted = List<Ml10FeatureSample>.of(current)
        ..sort((first, second) {
          final byFeature = first.features[feature].compareTo(
            second.features[feature],
          );
          return byFeature != 0 ? byFeature : first.id.compareTo(second.id);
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
            (leftSize / sorted.length) * _ml10Gini(leftCounts) -
            (rightSize / sorted.length) * _ml10Gini(rightCounts);
        if (gain > bestGain + 1e-12) {
          bestGain = gain;
          bestFeature = feature;
          bestThreshold = currentValue + (nextValue - currentValue) / 2;
        }
      }
    }

    if (bestFeature == null || bestThreshold == null) return node;
    final leftSamples = current
        .where((sample) => sample.features[bestFeature!] <= bestThreshold!)
        .toList();
    final rightSamples = current
        .where((sample) => sample.features[bestFeature!] > bestThreshold!)
        .toList();
    if (leftSamples.length < minSamplesLeaf ||
        rightSamples.length < minSamplesLeaf) {
      return node;
    }

    return Ml10TreeNode(
      depth: depth,
      sampleCount: current.length,
      classCounts: counts,
      probability: current.isEmpty ? 0.5 : counts[1] / current.length,
      feature: bestFeature,
      threshold: bestThreshold,
      gain: bestGain,
      left: grow(leftSamples, depth + 1),
      right: grow(rightSamples, depth + 1),
    );
  }

  return grow(samples, 0);
}

double predictMl10TreeProbability(Ml10TreeNode tree, List<double> features) {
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

double predictMl10ForestProbability(
  List<Ml10TreeNode> trees,
  List<double> features,
) {
  if (trees.isEmpty) return 0.5;
  return trees.fold<double>(
        0,
        (sum, tree) => sum + predictMl10TreeProbability(tree, features),
      ) /
      trees.length;
}

Ml10Forest fitMl10Forest({
  required List<Ml10FeatureSample> trainSamples,
  required List<Ml10FeatureSample> testSamples,
  int treeCount = 18,
  int maxDepth = 3,
  int featuresPerSplit = 2,
  bool bootstrap = true,
  double noise = 0.25,
}) {
  if (treeCount < 1 || treeCount > 40) {
    throw ArgumentError.value(treeCount, 'treeCount', 'Must be from 1 to 40.');
  }
  if (!noise.isFinite || noise < 0) {
    throw ArgumentError.value(
      noise,
      'noise',
      'Must be finite and nonnegative.',
    );
  }
  final trees = <Ml10TreeNode>[];
  final oobVotes = List<List<int>>.generate(trainSamples.length, (_) => [0, 0]);
  final importance = List<double>.filled(4, 0);
  final curve = <Ml10ErrorPoint>[];

  for (var treeIndex = 0; treeIndex < treeCount; treeIndex++) {
    final random = createMl10Random(
      9800 + treeIndex * 37 + (noise * 100).round(),
    );
    final included = <int>{};
    final samples = bootstrap
        ? List<Ml10FeatureSample>.generate(trainSamples.length, (_) {
            final index = (random() * trainSamples.length).floor();
            included.add(index);
            return trainSamples[index];
          })
        : trainSamples;
    final tree = fitMl10ClassificationTree(
      samples: samples,
      maxDepth: maxDepth,
      featuresPerSplit: featuresPerSplit,
      random: random,
      minSamplesLeaf: 2,
    );
    trees.add(tree);

    void addImportance(Ml10TreeNode node) {
      if (node.feature != null && node.left != null && node.right != null) {
        importance[node.feature!] += node.gain * node.sampleCount;
        addImportance(node.left!);
        addImportance(node.right!);
      }
    }

    addImportance(tree);

    if (bootstrap) {
      for (var index = 0; index < trainSamples.length; index++) {
        if (included.contains(index)) continue;
        final sample = trainSamples[index];
        final label = (predictMl10TreeProbability(tree, sample.features) >= 0.5)
            ? 1
            : 0;
        oobVotes[index][label]++;
      }
    }

    final testErrors = testSamples.where((sample) {
      final probability = predictMl10ForestProbability(trees, sample.features);
      return (probability >= 0.5 ? 1 : 0) != sample.label;
    }).length;
    final availableOob = oobVotes.where((votes) => votes[0] + votes[1] > 0);
    final availableOobCount = availableOob.length;
    final oobErrors = bootstrap && availableOobCount > 0
        ? oobVotes.indexed.where((entry) {
            final (index, votes) = entry;
            if (votes[0] + votes[1] == 0) return false;
            final prediction = votes[1] > votes[0] ? 1 : 0;
            return prediction != trainSamples[index].label;
          }).length
        : 0;
    curve.add(
      Ml10ErrorPoint(
        trees: treeIndex + 1,
        test: testSamples.isEmpty ? 0 : testErrors / testSamples.length,
        oob: !bootstrap || availableOobCount == 0
            ? null
            : oobErrors / availableOobCount,
      ),
    );
  }

  final importanceTotal = importance.fold<double>(
    0,
    (sum, value) => sum + value,
  );
  return Ml10Forest(
    trees: trees,
    curve: curve,
    importance: importanceTotal == 0
        ? importance
        : importance.map((value) => value / importanceTotal).toList(),
    oobVotes: oobVotes,
  );
}

double calculateMl10Accuracy(
  List<Ml10TreeNode> trees,
  List<Ml10FeatureSample> samples,
) {
  if (samples.isEmpty) return 0;
  final correct = samples.where((sample) {
    final probability = predictMl10ForestProbability(trees, sample.features);
    return (probability >= 0.5 ? 1 : 0) == sample.label;
  }).length;
  return correct / samples.length;
}

int _leafCount(Ml10TreeNode node) {
  if (node.isLeaf) return 1;
  return _leafCount(node.left!) + _leafCount(node.right!);
}

int _treeDepth(Ml10TreeNode node) {
  if (node.isLeaf) return node.depth;
  return math.max(_treeDepth(node.left!), _treeDepth(node.right!));
}

Ml10TreeLayout makeMl10TreeLayout(Ml10TreeNode tree) {
  final leaves = _leafCount(tree);
  final width = math.max(560, leaves * 105).toDouble();
  final maxDepth = _treeDepth(tree);
  final height = (maxDepth + 1) * 72 + 20.0;
  var leafIndex = 0;
  final nodes = <Ml10TreeNodePosition>[];
  final edges = <Ml10TreeEdge>[];

  double visit(Ml10TreeNode node, String key) {
    final y = 36 + node.depth * 72.0;
    if (node.isLeaf) {
      final x = leaves == 1 ? width / 2 : 52 + leafIndex * 105.0;
      leafIndex++;
      nodes.add(Ml10TreeNodePosition(node: node, x: x, y: y, key: key));
      return x;
    }
    final left = visit(node.left!, '$key-l');
    final right = visit(node.right!, '$key-r');
    final x = (left + right) / 2;
    nodes.add(Ml10TreeNodePosition(node: node, x: x, y: y, key: key));
    edges
      ..add(
        Ml10TreeEdge(x1: x, y1: y + 22, x2: left, y2: y + 50, key: '$key-l'),
      )
      ..add(
        Ml10TreeEdge(x1: x, y1: y + 22, x2: right, y2: y + 50, key: '$key-r'),
      );
    return x;
  }

  visit(tree, 'root');
  return Ml10TreeLayout(
    width: width,
    height: height,
    nodes: nodes,
    edges: edges,
  );
}

List<Ml10BoundaryCell> calculateMl10Boundary(
  List<Ml10TreeNode> trees, {
  int columns = 28,
  int rows = 22,
}) {
  if (columns < 1 || rows < 1) {
    throw ArgumentError('Boundary dimensions must be positive.');
  }
  return [
    for (var index = 0; index < columns * rows; index++)
      () {
        final column = index % columns;
        final row = index ~/ columns;
        final x =
            ml10PlotXMin +
            ((column + 0.5) / columns) * (ml10PlotXMax - ml10PlotXMin);
        final y =
            ml10PlotYMax - ((row + 0.5) / rows) * (ml10PlotYMax - ml10PlotYMin);
        return Ml10BoundaryCell(
          index: index,
          x: 30 + column * (520 / columns),
          y: 12 + row * (350 / rows),
          probability: predictMl10ForestProbability(
            trees,
            ml10FeatureValues(x, y),
          ),
        );
      }(),
  ];
}

String formatMl10Percent(double value) =>
    '${(value * 100).toStringAsFixed(1)}%';
