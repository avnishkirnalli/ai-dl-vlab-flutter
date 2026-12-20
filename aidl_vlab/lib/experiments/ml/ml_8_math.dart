import 'dart:math' as math;

typedef Ml8Random = double Function();

const ml8FeatureNames = ['Bias', 'x1', 'x2', 'x1²', 'x1 × x2', 'x2²'];

class Ml8Point {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml8Point({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml8Split {
  final List<Ml8Point> train;
  final List<Ml8Point> test;

  const Ml8Split({required this.train, required this.test});
}

class Ml8Model {
  final List<double> weights;
  final List<double> losses;
  final bool polynomial;

  const Ml8Model({
    required this.weights,
    required this.losses,
    required this.polynomial,
  });
}

class Ml8Confusion {
  final int trueNegative;
  final int falsePositive;
  final int falseNegative;
  final int truePositive;

  const Ml8Confusion({
    required this.trueNegative,
    required this.falsePositive,
    required this.falseNegative,
    required this.truePositive,
  });
}

class Ml8Evaluation {
  final Ml8Confusion confusion;
  final double accuracy;
  final double precision;
  final double recall;

  const Ml8Evaluation({
    required this.confusion,
    required this.accuracy,
    required this.precision,
    required this.recall,
  });
}

class Ml8GridCell {
  final double x;
  final double y;
  final double width;
  final double height;
  final double probability;
  final int label;

  const Ml8GridCell({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.probability,
    required this.label,
  });
}

class Ml8Boundary {
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const Ml8Boundary({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });
}

class Ml8DecisionSurface {
  final List<Ml8GridCell> cells;
  final List<Ml8Boundary> boundaries;

  const Ml8DecisionSurface({required this.cells, required this.boundaries});
}

Ml8Random createMl8Random(int seed) {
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

Ml8Random createMl8NormalRandom(Ml8Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml8Point> makeMl8Dataset({
  int samplesPerClass = 48,
  double noise = 0.55,
  int seed = 802,
  Ml8Random? random,
}) {
  if (samplesPerClass < 2) {
    throw ArgumentError.value(
      samplesPerClass,
      'samplesPerClass',
      'Must be at least two.',
    );
  }
  final normal = createMl8NormalRandom(random ?? createMl8Random(seed));
  final points = <Ml8Point>[];
  for (var index = 0; index < samplesPerClass; index++) {
    for (final label in [0, 1]) {
      final center = 1.05;
      points.add(
        Ml8Point(
          id: label * samplesPerClass + index,
          x: (label == 0 ? -center : center) + normal() * noise,
          y: (label == 0 ? -0.2 : 0.2) + normal() * noise,
          label: label,
        ),
      );
    }
  }
  return points;
}

Ml8Split splitMl8Data(
  List<Ml8Point> points, {
  double testFraction = 0.25,
  int seed = 117,
  Ml8Random? random,
}) {
  final nextRandom = random ?? createMl8Random(seed);
  final train = <Ml8Point>[];
  final test = <Ml8Point>[];
  final labels = points.map((point) => point.label).toSet().toList()..sort();
  for (final label in labels) {
    final group = points.where((point) => point.label == label).toList();
    for (var index = group.length - 1; index > 0; index--) {
      final swapIndex = (nextRandom() * (index + 1)).floor();
      final current = group[index];
      group[index] = group[swapIndex];
      group[swapIndex] = current;
    }
    final testCount = math
        .max(1, (group.length * testFraction).floor())
        .toInt();
    test.addAll(group.take(testCount));
    train.addAll(group.skip(testCount));
  }
  return Ml8Split(train: train, test: test);
}

List<double> ml8Features(Ml8Point point, {required bool polynomial}) {
  return polynomial
      ? [
          1,
          point.x,
          point.y,
          point.x * point.x,
          point.x * point.y,
          point.y * point.y,
        ]
      : [1, point.x, point.y];
}

double _clampMl8(double value, double minimum, double maximum) =>
    math.max(minimum, math.min(maximum, value)).toDouble();

double sigmoidMl8(double value) =>
    1 / (1 + math.exp(-_clampMl8(value, -30, 30)));

Ml8Model trainMl8Logistic({
  required List<Ml8Point> samples,
  required double learningRate,
  required double regularization,
  required bool polynomial,
  int epochs = 450,
}) {
  if (samples.isEmpty || epochs < 1) {
    throw ArgumentError('Training data and epoch count must be non-empty.');
  }
  final width = polynomial ? 6 : 3;
  final weights = List<double>.filled(width, 0);
  final losses = <double>[];
  final data = [
    for (final sample in samples)
      (x: ml8Features(sample, polynomial: polynomial), y: sample.label),
  ];

  for (var epoch = 0; epoch < epochs; epoch++) {
    final gradient = List<double>.filled(width, 0);
    for (final sample in data) {
      var logit = 0.0;
      for (var index = 0; index < width; index++) {
        logit += sample.x[index] * weights[index];
      }
      final error = sigmoidMl8(logit) - sample.y;
      for (var index = 0; index < width; index++) {
        gradient[index] += error * sample.x[index];
      }
    }
    for (var index = 0; index < width; index++) {
      final penalty = index == 0 ? 0.0 : regularization * weights[index];
      weights[index] -=
          learningRate * (gradient[index] / data.length + penalty);
    }

    if (epoch % 5 == 0 || epoch == epochs - 1) {
      var loss = 0.0;
      for (final sample in data) {
        var logit = 0.0;
        for (var index = 0; index < width; index++) {
          logit += sample.x[index] * weights[index];
        }
        final probability = _clampMl8(sigmoidMl8(logit), 1e-8, 1 - 1e-8);
        loss +=
            -sample.y * math.log(probability) -
            (1 - sample.y) * math.log(1 - probability);
      }
      losses.add(loss / data.length);
    }
  }
  return Ml8Model(weights: weights, losses: losses, polynomial: polynomial);
}

double probabilityMl8(Ml8Model model, Ml8Point point) {
  final features = ml8Features(point, polynomial: model.polynomial);
  var logit = 0.0;
  for (var index = 0; index < features.length; index++) {
    logit += features[index] * model.weights[index];
  }
  return sigmoidMl8(logit);
}

Ml8Evaluation evaluateMl8Model({
  required Ml8Model model,
  required List<Ml8Point> testing,
  required double threshold,
}) {
  var trueNegative = 0;
  var falsePositive = 0;
  var falseNegative = 0;
  var truePositive = 0;
  var correct = 0;
  for (final point in testing) {
    final predicted = probabilityMl8(model, point) >= threshold ? 1 : 0;
    if (predicted == point.label) correct++;
    if (point.label == 0 && predicted == 0) trueNegative++;
    if (point.label == 0 && predicted == 1) falsePositive++;
    if (point.label == 1 && predicted == 0) falseNegative++;
    if (point.label == 1 && predicted == 1) truePositive++;
  }
  double safeDivide(int numerator, int denominator) =>
      denominator == 0 ? 0 : numerator / denominator;
  return Ml8Evaluation(
    confusion: Ml8Confusion(
      trueNegative: trueNegative,
      falsePositive: falsePositive,
      falseNegative: falseNegative,
      truePositive: truePositive,
    ),
    accuracy: safeDivide(correct, testing.length),
    precision: safeDivide(truePositive, truePositive + falsePositive),
    recall: safeDivide(truePositive, truePositive + falseNegative),
  );
}

Ml8DecisionSurface calculateMl8DecisionSurface({
  required Ml8Model model,
  required double threshold,
  int columns = 32,
  int rows = 24,
}) {
  if (columns < 1 || rows < 1) {
    throw ArgumentError('Grid dimensions must be positive.');
  }
  const xMin = -2.4;
  const xMax = 2.4;
  const yMin = -2.1;
  const yMax = 2.1;
  const plotWidth = 520.0;
  const plotHeight = 350.0;
  final cellWidth = plotWidth / columns;
  final cellHeight = plotHeight / rows;
  final cells = <Ml8GridCell>[];
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      final point = Ml8Point(
        id: row * columns + column,
        x: xMin + ((column + 0.5) / columns) * (xMax - xMin),
        y: yMax - ((row + 0.5) / rows) * (yMax - yMin),
        label: 0,
      );
      final probability = probabilityMl8(model, point);
      cells.add(
        Ml8GridCell(
          x: 30 + column * cellWidth,
          y: 12 + row * cellHeight,
          width: cellWidth + 0.4,
          height: cellHeight + 0.4,
          probability: probability,
          label: probability >= threshold ? 1 : 0,
        ),
      );
    }
  }
  final boundaries = <Ml8Boundary>[];
  for (var index = 0; index < cells.length; index++) {
    final cell = cells[index];
    final column = index % columns;
    final row = index ~/ columns;
    if (column < columns - 1 && cells[index + 1].label != cell.label) {
      boundaries.add(
        Ml8Boundary(
          x1: cell.x + cell.width - 0.2,
          x2: cell.x + cell.width - 0.2,
          y1: cell.y,
          y2: cell.y + cell.height,
        ),
      );
    }
    if (row < rows - 1 && cells[index + columns].label != cell.label) {
      boundaries.add(
        Ml8Boundary(
          x1: cell.x,
          x2: cell.x + cell.width,
          y1: cell.y + cell.height - 0.2,
          y2: cell.y + cell.height - 0.2,
        ),
      );
    }
  }
  return Ml8DecisionSurface(cells: cells, boundaries: boundaries);
}

Ml8Point mapMl8Tap({
  required double dx,
  required double dy,
  required double width,
  required double height,
  required int id,
  required int label,
}) {
  if (width <= 0 || height <= 0 || (label != 0 && label != 1)) {
    throw ArgumentError('Canvas dimensions and class label are invalid.');
  }
  const xMin = -2.4;
  const xMax = 2.4;
  const yMin = -2.1;
  const yMax = 2.1;
  final viewX = dx / width * 560;
  final viewY = dy / height * 390;
  final x = xMin + _clampMl8((viewX - 30) / 520, 0, 1) * (xMax - xMin);
  final y = yMax - _clampMl8((viewY - 12) / 350, 0, 1) * (yMax - yMin);
  return Ml8Point(id: id, x: x, y: y, label: label);
}

String formatMl8Percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
