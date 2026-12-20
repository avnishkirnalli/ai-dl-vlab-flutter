import 'dart:math' as math;

enum Ml1Criterion { gini, entropy }

typedef Ml1Random = double Function();

class Ml1Sample {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml1Sample({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml1DatasetSplit {
  final List<Ml1Sample> train;
  final List<Ml1Sample> test;

  const Ml1DatasetSplit({required this.train, required this.test});
}

class Ml1TreeNode {
  final int depth;
  final int sampleCount;
  final List<int> classCounts;
  final int predictedClass;
  final int? feature;
  final double? threshold;
  final Ml1TreeNode? left;
  final Ml1TreeNode? right;

  const Ml1TreeNode({
    required this.depth,
    required this.sampleCount,
    required this.classCounts,
    required this.predictedClass,
    this.feature,
    this.threshold,
    this.left,
    this.right,
  });

  bool get isLeaf => left == null || right == null;
}

class Ml1DepthAccuracy {
  final int depth;
  final double train;
  final double test;

  const Ml1DepthAccuracy({
    required this.depth,
    required this.train,
    required this.test,
  });
}

Ml1Random createMl1Random(int seed) {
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

Ml1Random createMl1NormalRandom(Ml1Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml1Sample> createMl1Dataset({
  double noise = 0.2,
  int seed = 431,
  Ml1Random? random,
}) {
  final normal = createMl1NormalRandom(random ?? createMl1Random(seed));
  const samplesPerClass = 80;
  final samples = <Ml1Sample>[];

  for (var index = 0; index < samplesPerClass; index++) {
    final angle = math.pi * index / (samplesPerClass - 1);
    samples.add(
      Ml1Sample(
        id: index,
        x: math.cos(angle) + noise * normal(),
        y: math.sin(angle) + noise * normal(),
        label: 0,
      ),
    );
  }

  for (var index = 0; index < samplesPerClass; index++) {
    final angle = math.pi * index / (samplesPerClass - 1);
    samples.add(
      Ml1Sample(
        id: samplesPerClass + index,
        x: 1 - math.cos(angle) + noise * normal(),
        y: 0.5 - math.sin(angle) + noise * normal(),
        label: 1,
      ),
    );
  }

  return samples;
}

Ml1DatasetSplit splitMl1Dataset(
  List<Ml1Sample> samples, {
  double testFraction = 0.25,
  int seed = 90210,
  Ml1Random? random,
}) {
  final nextRandom = random ?? createMl1Random(seed);
  final train = <Ml1Sample>[];
  final test = <Ml1Sample>[];

  for (final label in [0, 1]) {
    final classSamples = samples
        .where((sample) => sample.label == label)
        .toList();
    for (var index = classSamples.length - 1; index > 0; index--) {
      final swapIndex = (nextRandom() * (index + 1)).floor();
      final current = classSamples[index];
      classSamples[index] = classSamples[swapIndex];
      classSamples[swapIndex] = current;
    }

    final testCount = (classSamples.length * testFraction).floor();
    test.addAll(classSamples.take(testCount));
    train.addAll(classSamples.skip(testCount));
  }

  return Ml1DatasetSplit(train: train, test: test);
}

double ml1Impurity(List<int> counts, Ml1Criterion criterion) {
  final total = counts.fold<int>(0, (sum, count) => sum + count);
  if (total == 0) return 0;

  if (criterion == Ml1Criterion.entropy) {
    var entropy = 0.0;
    for (final count in counts) {
      if (count == 0) continue;
      final probability = count / total;
      entropy -= probability * (math.log(probability) / math.ln2);
    }
    return entropy;
  }

  var squaredProbabilitySum = 0.0;
  for (final count in counts) {
    final probability = count / total;
    squaredProbabilitySum += probability * probability;
  }
  return 1 - squaredProbabilitySum;
}

Ml1TreeNode fitMl1Tree(
  List<Ml1Sample> samples, {
  required int maxDepth,
  required int minSamplesLeaf,
  required Ml1Criterion criterion,
}) {
  List<int> countLabels(List<Ml1Sample> current) {
    final counts = [0, 0];
    for (final sample in current) {
      counts[sample.label] += 1;
    }
    return counts;
  }

  double featureValue(Ml1Sample sample, int feature) =>
      feature == 0 ? sample.x : sample.y;

  Ml1TreeNode grow(List<Ml1Sample> current, int depth) {
    final classCounts = countLabels(current);
    final predictedClass = classCounts[1] > classCounts[0] ? 1 : 0;
    final node = Ml1TreeNode(
      depth: depth,
      sampleCount: current.length,
      classCounts: classCounts,
      predictedClass: predictedClass,
    );

    if (depth >= maxDepth ||
        classCounts[0] == 0 ||
        classCounts[1] == 0 ||
        current.length < minSamplesLeaf * 2) {
      return node;
    }

    final parentImpurity = ml1Impurity(classCounts, criterion);
    var bestGain = 0.0;
    int? bestFeature;
    double? bestThreshold;

    for (final feature in [0, 1]) {
      final sorted = List<Ml1Sample>.of(current)
        ..sort((first, second) {
          final difference = featureValue(
            first,
            feature,
          ).compareTo(featureValue(second, feature));
          return difference != 0 ? difference : first.id.compareTo(second.id);
        });
      final leftCounts = [0, 0];

      for (var index = 0; index < sorted.length - 1; index++) {
        leftCounts[sorted[index].label] += 1;
        final leftSize = index + 1;
        final rightSize = sorted.length - leftSize;
        if (leftSize < minSamplesLeaf || rightSize < minSamplesLeaf) continue;

        final currentValue = featureValue(sorted[index], feature);
        final nextValue = featureValue(sorted[index + 1], feature);
        if (currentValue == nextValue) continue;

        final rightCounts = [
          classCounts[0] - leftCounts[0],
          classCounts[1] - leftCounts[1],
        ];
        final weightedImpurity =
            leftSize / sorted.length * ml1Impurity(leftCounts, criterion) +
            rightSize / sorted.length * ml1Impurity(rightCounts, criterion);
        final gain = parentImpurity - weightedImpurity;

        if (gain > bestGain + 1e-12) {
          bestGain = gain;
          bestFeature = feature;
          bestThreshold = currentValue + (nextValue - currentValue) / 2;
        }
      }
    }

    if (bestFeature == null || bestThreshold == null) return node;
    final leftSamples = current
        .where((sample) => featureValue(sample, bestFeature!) <= bestThreshold!)
        .toList();
    final rightSamples = current
        .where((sample) => featureValue(sample, bestFeature!) > bestThreshold!)
        .toList();
    if (leftSamples.length < minSamplesLeaf ||
        rightSamples.length < minSamplesLeaf) {
      return node;
    }

    return Ml1TreeNode(
      depth: depth,
      sampleCount: current.length,
      classCounts: classCounts,
      predictedClass: predictedClass,
      feature: bestFeature,
      threshold: bestThreshold,
      left: grow(leftSamples, depth + 1),
      right: grow(rightSamples, depth + 1),
    );
  }

  return grow(samples, 0);
}

int predictMl1Tree(Ml1TreeNode tree, double x, double y) {
  var current = tree;
  while (!current.isLeaf &&
      current.feature != null &&
      current.threshold != null) {
    final value = current.feature == 0 ? x : y;
    current = value <= current.threshold! ? current.left! : current.right!;
  }
  return current.predictedClass;
}

double ml1Accuracy(Ml1TreeNode tree, List<Ml1Sample> samples) {
  if (samples.isEmpty) return 0;
  var correct = 0;
  for (final sample in samples) {
    if (predictMl1Tree(tree, sample.x, sample.y) == sample.label) {
      correct++;
    }
  }
  return correct / samples.length;
}

int ml1CountLeaves(Ml1TreeNode node) {
  if (node.isLeaf) return 1;
  return ml1CountLeaves(node.left!) + ml1CountLeaves(node.right!);
}

int ml1CountNodes(Ml1TreeNode node) {
  if (node.isLeaf) return 1;
  return 1 + ml1CountNodes(node.left!) + ml1CountNodes(node.right!);
}

int ml1TreeDepth(Ml1TreeNode node) {
  if (node.isLeaf) return node.depth;
  final leftDepth = ml1TreeDepth(node.left!);
  final rightDepth = ml1TreeDepth(node.right!);
  return leftDepth > rightDepth ? leftDepth : rightDepth;
}

List<Ml1DepthAccuracy> ml1AccuracyByDepth({
  required List<Ml1Sample> train,
  required List<Ml1Sample> test,
  required int minSamplesLeaf,
  required Ml1Criterion criterion,
  int maximumDepth = 8,
}) {
  return [
    for (var depth = 1; depth <= maximumDepth; depth++)
      () {
        final tree = fitMl1Tree(
          train,
          maxDepth: depth,
          minSamplesLeaf: minSamplesLeaf,
          criterion: criterion,
        );
        return Ml1DepthAccuracy(
          depth: depth,
          train: ml1Accuracy(tree, train),
          test: ml1Accuracy(tree, test),
        );
      }(),
  ];
}
