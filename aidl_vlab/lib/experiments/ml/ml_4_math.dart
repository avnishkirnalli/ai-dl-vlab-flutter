import 'dart:math' as math;

typedef Ml4Random = double Function();

class Ml4Sample {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml4Sample({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml4ScoredSample {
  final int id;
  final int label;
  final double score;

  const Ml4ScoredSample({
    required this.id,
    required this.label,
    required this.score,
  });
}

class Ml4Split {
  final List<Ml4Sample> train;
  final List<Ml4Sample> test;

  const Ml4Split({required this.train, required this.test});
}

class Ml4Confusion {
  final int tn;
  final int fp;
  final int fn;
  final int tp;

  const Ml4Confusion({
    required this.tn,
    required this.fp,
    required this.fn,
    required this.tp,
  });
}

class Ml4Rates extends Ml4Confusion {
  final double accuracy;
  final double precision;
  final double recall;
  final double f1;
  final double falsePositiveRate;
  final double truePositiveRate;

  const Ml4Rates({
    required super.tn,
    required super.fp,
    required super.fn,
    required super.tp,
    required this.accuracy,
    required this.precision,
    required this.recall,
    required this.f1,
    required this.falsePositiveRate,
    required this.truePositiveRate,
  });
}

class Ml4RocPoint {
  final double threshold;
  final double falsePositiveRate;
  final double truePositiveRate;

  const Ml4RocPoint({
    required this.threshold,
    required this.falsePositiveRate,
    required this.truePositiveRate,
  });
}

Ml4Random createMl4Random(int seed) {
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

Ml4Random createMl4NormalRandom(Ml4Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml4Sample> makeMl4Data({
  double positivePercent = 40,
  int seed = 7104,
  Ml4Random? random,
}) {
  const dataSize = 80;
  final normal = createMl4NormalRandom(random ?? createMl4Random(seed));
  final positiveCount = (dataSize * positivePercent / 100).round();
  final negativeCount = dataSize - positiveCount;
  final samples = <Ml4Sample>[];

  for (final (label, count) in [(0, negativeCount), (1, positiveCount)]) {
    for (var index = 0; index < count; index++) {
      samples.add(
        Ml4Sample(
          id: samples.length,
          x: (label == 1 ? 0.8 : -0.8) + normal() * 0.78,
          y: (label == 1 ? 0.35 : -0.3) + normal() * 0.82,
          label: label,
        ),
      );
    }
  }
  return samples;
}

List<T> _shuffleMl4<T>(List<T> values, Ml4Random random) {
  final shuffled = List<T>.of(values);
  for (var index = shuffled.length - 1; index > 0; index--) {
    final swap = (random() * (index + 1)).floor();
    final current = shuffled[index];
    shuffled[index] = shuffled[swap];
    shuffled[swap] = current;
  }
  return shuffled;
}

Ml4Split splitMl4Data(
  List<Ml4Sample> samples,
  double trainingPercent, {
  int seed = 9021,
  Ml4Random? random,
}) {
  final nextRandom = random ?? createMl4Random(seed);
  final train = <Ml4Sample>[];
  final test = <Ml4Sample>[];

  for (final label in [0, 1]) {
    final group = _shuffleMl4(
      samples.where((sample) => sample.label == label).toList(),
      nextRandom,
    );
    final trainCount = math
        .max(
          1,
          math.min(
            group.length - 1,
            (group.length * trainingPercent / 100).round(),
          ),
        )
        .toInt();
    train.addAll(group.take(trainCount));
    test.addAll(group.skip(trainCount));
  }
  return Ml4Split(train: train, test: test);
}

List<List<Ml4Sample>> makeMl4Folds(
  List<Ml4Sample> samples,
  int foldCount, {
  int seed = 317,
  Ml4Random? random,
}) {
  if (foldCount < 1) {
    throw ArgumentError.value(foldCount, 'foldCount', 'Must be at least one.');
  }
  final nextRandom = random ?? createMl4Random(seed);
  final folds = List<List<Ml4Sample>>.generate(foldCount, (_) => []);
  for (final label in [0, 1]) {
    final group = _shuffleMl4(
      samples.where((sample) => sample.label == label).toList(),
      nextRandom,
    );
    for (var index = 0; index < group.length; index++) {
      folds[index % foldCount].add(group[index]);
    }
  }
  return folds;
}

double probabilityOfMl4ClassOne(List<Ml4Sample> training, Ml4Sample query) {
  if (training.isEmpty) return 0.5;
  final neighbors =
      [
        for (var index = 0; index < training.length; index++)
          (
            sample: training[index],
            distance: math.sqrt(
              math.pow(training[index].x - query.x, 2) +
                  math.pow(training[index].y - query.y, 2),
            ),
            index: index,
          ),
      ]..sort((first, second) {
        final byDistance = first.distance.compareTo(second.distance);
        return byDistance != 0
            ? byDistance
            : first.index.compareTo(second.index);
      });
  final count = math.min(5, training.length).toInt();
  return neighbors
          .take(count)
          .fold<int>(0, (sum, neighbor) => sum + neighbor.sample.label) /
      count;
}

List<Ml4ScoredSample> scoreMl4Samples(
  List<Ml4Sample> training,
  List<Ml4Sample> samples,
) {
  return [
    for (final sample in samples)
      Ml4ScoredSample(
        id: sample.id,
        label: sample.label,
        score: probabilityOfMl4ClassOne(training, sample),
      ),
  ];
}

Ml4Confusion confusionForMl4(List<Ml4ScoredSample> samples, double threshold) {
  var tn = 0;
  var fp = 0;
  var fn = 0;
  var tp = 0;
  for (final sample in samples) {
    final predicted = sample.score >= threshold ? 1 : 0;
    if (sample.label == 1 && predicted == 1) {
      tp++;
    } else if (sample.label == 0 && predicted == 0) {
      tn++;
    } else if (sample.label == 0) {
      fp++;
    } else {
      fn++;
    }
  }
  return Ml4Confusion(tn: tn, fp: fp, fn: fn, tp: tp);
}

double _safeMl4Divide(num numerator, num denominator) {
  return denominator == 0 ? 0.0 : numerator / denominator;
}

Ml4Rates calculateMl4Rates(List<Ml4ScoredSample> samples, double threshold) {
  final counts = confusionForMl4(samples, threshold);
  final precision = _safeMl4Divide(counts.tp, counts.tp + counts.fp);
  final recall = _safeMl4Divide(counts.tp, counts.tp + counts.fn);
  return Ml4Rates(
    tn: counts.tn,
    fp: counts.fp,
    fn: counts.fn,
    tp: counts.tp,
    accuracy: _safeMl4Divide(counts.tp + counts.tn, samples.length),
    precision: precision,
    recall: recall,
    f1: _safeMl4Divide(2 * precision * recall, precision + recall),
    falsePositiveRate: _safeMl4Divide(counts.fp, counts.fp + counts.tn),
    truePositiveRate: recall,
  );
}

List<Ml4RocPoint> calculateMl4RocPoints(List<Ml4ScoredSample> samples) {
  final thresholds = <double>[
    double.infinity,
    ...samples.map((sample) => sample.score).toSet(),
    double.negativeInfinity,
  ]..sort((first, second) => second.compareTo(first));

  return [
    for (final threshold in thresholds)
      () {
        final rates = calculateMl4Rates(samples, threshold);
        return Ml4RocPoint(
          threshold: threshold,
          falsePositiveRate: rates.falsePositiveRate,
          truePositiveRate: rates.truePositiveRate,
        );
      }(),
  ];
}

List<double> calculateMl4FoldAccuracies(
  List<Ml4Sample> samples,
  List<List<Ml4Sample>> folds,
) {
  return [
    for (final validation in folds)
      () {
        final validationIds = validation.map((sample) => sample.id).toSet();
        final training = samples
            .where((sample) => !validationIds.contains(sample.id))
            .toList();
        final scores = scoreMl4Samples(training, validation);
        return calculateMl4Rates(scores, 0.5).accuracy;
      }(),
  ];
}

String formatMl4Percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
