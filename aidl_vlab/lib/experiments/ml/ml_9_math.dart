import 'dart:math' as math;

enum Ml9Dataset { separable, overlap, circles }

enum Ml9Kernel { linear, polynomial, rbf }

typedef Ml9Random = double Function();

class Ml9Point {
  final int id;
  final double x;
  final double y;
  final int label;

  const Ml9Point({
    required this.id,
    required this.x,
    required this.y,
    required this.label,
  });
}

class Ml9Split {
  final List<Ml9Point> train;
  final List<Ml9Point> test;

  const Ml9Split({required this.train, required this.test});
}

class Ml9Model {
  final List<double> alphas;
  final double bias;
  final List<Ml9Point> training;

  const Ml9Model({
    required this.alphas,
    required this.bias,
    required this.training,
  });
}

class Ml9GridCell {
  final double x;
  final double y;
  final double width;
  final double height;
  final double decision;

  const Ml9GridCell({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.decision,
  });
}

class Ml9ContourSegment {
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final int levelIndex;

  const Ml9ContourSegment({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.levelIndex,
  });
}

class Ml9DecisionSurface {
  final List<Ml9GridCell> cells;
  final List<Ml9ContourSegment> contours;

  const Ml9DecisionSurface({required this.cells, required this.contours});
}

Ml9Random createMl9Random(int seed) {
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

Ml9Random createMl9NormalRandom(Ml9Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml9Point> makeMl9Dataset({
  Ml9Dataset kind = Ml9Dataset.separable,
  int samplesPerClass = 45,
  double noise = 0.3,
  int seed = 120,
  Ml9Random? random,
}) {
  if (samplesPerClass < 1) {
    throw ArgumentError.value(
      samplesPerClass,
      'samplesPerClass',
      'Must be positive.',
    );
  }
  final nextRandom = random ?? createMl9Random(seed);
  final normal = createMl9NormalRandom(nextRandom);
  final points = <Ml9Point>[];
  for (var index = 0; index < samplesPerClass; index++) {
    final angle = 2 * math.pi * index / samplesPerClass;
    for (final label in [0, 1]) {
      late double x;
      late double y;
      if (kind == Ml9Dataset.circles) {
        final radius = label == 0 ? 0.55 : 1.25;
        x = radius * math.cos(angle);
        y = radius * math.sin(angle);
      } else {
        final center = kind == Ml9Dataset.separable ? 1.05 : 0.62;
        x = (label == 0 ? -center : center) + normal() * noise;
        y = (label == 0 ? -0.2 : 0.2) + normal() * noise;
      }
      if (kind == Ml9Dataset.circles) {
        x += normal() * noise;
        y += normal() * noise;
      }
      points.add(
        Ml9Point(id: label * samplesPerClass + index, x: x, y: y, label: label),
      );
    }
  }
  return points;
}

Ml9Split splitMl9Data(
  List<Ml9Point> points, {
  double testFraction = 0.25,
  int seed = 551,
  Ml9Random? random,
}) {
  final nextRandom = random ?? createMl9Random(seed);
  final train = <Ml9Point>[];
  final test = <Ml9Point>[];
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
  return Ml9Split(train: train, test: test);
}

double calculateMl9Kernel(
  Ml9Point first,
  Ml9Point second,
  Ml9Kernel kernel,
  double gamma,
) {
  final dot = first.x * second.x + first.y * second.y;
  return switch (kernel) {
    Ml9Kernel.linear => dot,
    Ml9Kernel.polynomial => math.pow(gamma * dot + 1, 2).toDouble(),
    Ml9Kernel.rbf => math.exp(
      -gamma *
          ((first.x - second.x) * (first.x - second.x) +
              (first.y - second.y) * (first.y - second.y)),
    ),
  };
}

double _clampMl9(double value, double minimum, double maximum) =>
    math.max(minimum, math.min(maximum, value)).toDouble();

Ml9Model trainMl9Svm({
  required List<Ml9Point> training,
  required Ml9Kernel kernel,
  required double penalty,
  required double gamma,
  int maximumSweeps = 35,
  int requiredStablePasses = 6,
}) {
  if (penalty <= 0 ||
      gamma <= 0 ||
      maximumSweeps < 1 ||
      requiredStablePasses < 1) {
    throw ArgumentError('SVM parameters and limits must be positive.');
  }
  final labels = [for (final point in training) point.label == 1 ? 1.0 : -1.0];
  final alphas = List<double>.filled(training.length, 0);
  final kernelValues = [
    for (final first in training)
      [
        for (final second in training)
          calculateMl9Kernel(first, second, kernel, gamma),
      ],
  ];
  var bias = 0.0;

  double decisionAt(int targetIndex) {
    var result = bias;
    for (var index = 0; index < training.length; index++) {
      result +=
          alphas[index] * labels[index] * kernelValues[index][targetIndex];
    }
    return result;
  }

  var stablePasses = 0;
  var sweep = 0;
  while (stablePasses < requiredStablePasses && sweep < maximumSweeps) {
    var changes = 0;
    for (var firstIndex = 0; firstIndex < training.length; firstIndex++) {
      final firstError = decisionAt(firstIndex) - labels[firstIndex];
      if (!((labels[firstIndex] * firstError < -1e-3 &&
              alphas[firstIndex] < penalty - 1e-5) ||
          (labels[firstIndex] * firstError > 1e-3 &&
              alphas[firstIndex] > 1e-5))) {
        continue;
      }

      var secondIndex = -1;
      var secondError = 0.0;
      var largestDifference = -1.0;
      for (var candidate = 0; candidate < training.length; candidate++) {
        if (candidate == firstIndex) continue;
        final error = decisionAt(candidate) - labels[candidate];
        final difference = (firstError - error).abs();
        if (difference > largestDifference) {
          largestDifference = difference;
          secondIndex = candidate;
          secondError = error;
        }
      }
      if (secondIndex < 0) continue;

      final firstAlpha = alphas[firstIndex];
      final secondAlpha = alphas[secondIndex];
      late double lower;
      late double upper;
      if (labels[firstIndex] != labels[secondIndex]) {
        lower = math.max(0, secondAlpha - firstAlpha).toDouble();
        upper = math
            .min(penalty, penalty + secondAlpha - firstAlpha)
            .toDouble();
      } else {
        lower = math.max(0, firstAlpha + secondAlpha - penalty).toDouble();
        upper = math.min(penalty, firstAlpha + secondAlpha).toDouble();
      }
      if ((upper - lower).abs() < 1e-10) continue;

      final eta =
          2 * kernelValues[firstIndex][secondIndex] -
          kernelValues[firstIndex][firstIndex] -
          kernelValues[secondIndex][secondIndex];
      if (eta >= -1e-12) continue;

      final nextSecond = _clampMl9(
        secondAlpha - (labels[secondIndex] * (firstError - secondError)) / eta,
        lower,
        upper,
      );
      if ((nextSecond - secondAlpha).abs() < 1e-5) continue;
      final nextFirst =
          firstAlpha +
          labels[firstIndex] * labels[secondIndex] * (secondAlpha - nextSecond);
      alphas[firstIndex] = nextFirst;
      alphas[secondIndex] = nextSecond;

      final firstBias =
          bias -
          firstError -
          labels[firstIndex] *
              (nextFirst - firstAlpha) *
              kernelValues[firstIndex][firstIndex] -
          labels[secondIndex] *
              (nextSecond - secondAlpha) *
              kernelValues[firstIndex][secondIndex];
      final secondBias =
          bias -
          secondError -
          labels[firstIndex] *
              (nextFirst - firstAlpha) *
              kernelValues[firstIndex][secondIndex] -
          labels[secondIndex] *
              (nextSecond - secondAlpha) *
              kernelValues[secondIndex][secondIndex];
      if (nextFirst > 1e-5 && nextFirst < penalty - 1e-5) {
        bias = firstBias;
      } else if (nextSecond > 1e-5 && nextSecond < penalty - 1e-5) {
        bias = secondBias;
      } else {
        bias = (firstBias + secondBias) / 2;
      }
      changes++;
    }
    stablePasses = changes == 0 ? stablePasses + 1 : 0;
    sweep++;
  }

  return Ml9Model(alphas: alphas, bias: bias, training: training);
}

double decisionMl9(
  Ml9Model model,
  Ml9Point point,
  Ml9Kernel kernel,
  double gamma,
) {
  var result = model.bias;
  for (var index = 0; index < model.training.length; index++) {
    final sample = model.training[index];
    result +=
        model.alphas[index] *
        (sample.label == 1 ? 1 : -1) *
        calculateMl9Kernel(sample, point, kernel, gamma);
  }
  return result;
}

double accuracyMl9(
  Ml9Model model,
  List<Ml9Point> points,
  Ml9Kernel kernel,
  double gamma,
) {
  if (points.isEmpty) return 0;
  var correct = 0;
  for (final point in points) {
    final predicted = decisionMl9(model, point, kernel, gamma) >= 0 ? 1 : 0;
    if (predicted == point.label) correct++;
  }
  return correct / points.length;
}

Set<int> supportMl9Ids(Ml9Model model, {double minimumAlpha = 1e-4}) {
  return {
    for (var index = 0; index < model.training.length; index++)
      if (model.alphas[index] > minimumAlpha) model.training[index].id,
  };
}

Ml9DecisionSurface calculateMl9DecisionSurface({
  required Ml9Model model,
  required Ml9Kernel kernel,
  required double gamma,
  int columns = 32,
  int rows = 24,
}) {
  if (columns < 1 || rows < 1) {
    throw ArgumentError('Grid dimensions must be positive.');
  }
  const xMin = -2.3;
  const xMax = 2.3;
  const yMin = -2.1;
  const yMax = 2.1;
  const plotWidth = 520.0;
  const plotHeight = 350.0;
  final cellWidth = plotWidth / columns;
  final cellHeight = plotHeight / rows;
  final values = List<List<double>>.generate(rows, (row) {
    return [
      for (var column = 0; column < columns; column++)
        decisionMl9(
          model,
          Ml9Point(
            id: row * columns + column,
            x: xMin + ((column + 0.5) / columns) * (xMax - xMin),
            y: yMax - ((row + 0.5) / rows) * (yMax - yMin),
            label: 0,
          ),
          kernel,
          gamma,
        ),
    ];
  });
  final cells = <Ml9GridCell>[
    for (var row = 0; row < rows; row++)
      for (var column = 0; column < columns; column++)
        Ml9GridCell(
          x: 30 + column * cellWidth,
          y: 12 + row * cellHeight,
          width: cellWidth + 0.4,
          height: cellHeight + 0.4,
          decision: values[row][column],
        ),
  ];
  final contours = <Ml9ContourSegment>[];
  for (final (levelIndex, level) in [-1.0, 0.0, 1.0].indexed) {
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final value = values[row][column];
        if (column < columns - 1 &&
            (value - level) * (values[row][column + 1] - level) <= 0) {
          contours.add(
            Ml9ContourSegment(
              x1: 30 + (column + 1) * cellWidth,
              x2: 30 + (column + 1) * cellWidth,
              y1: 12 + row * cellHeight,
              y2: 12 + (row + 1) * cellHeight,
              levelIndex: levelIndex,
            ),
          );
        }
        if (row < rows - 1 &&
            (value - level) * (values[row + 1][column] - level) <= 0) {
          contours.add(
            Ml9ContourSegment(
              x1: 30 + column * cellWidth,
              x2: 30 + (column + 1) * cellWidth,
              y1: 12 + (row + 1) * cellHeight,
              y2: 12 + (row + 1) * cellHeight,
              levelIndex: levelIndex,
            ),
          );
        }
      }
    }
  }
  return Ml9DecisionSurface(cells: cells, contours: contours);
}

Ml9Point mapMl9PlotPosition({
  required double dx,
  required double dy,
  required double width,
  required double height,
  required int id,
  required int label,
}) {
  if (width <= 0 || height <= 0 || (label != 0 && label != 1)) {
    throw ArgumentError('Canvas dimensions or class label are invalid.');
  }
  const xMin = -2.3;
  const xMax = 2.3;
  const yMin = -2.1;
  const yMax = 2.1;
  final viewX = dx / width * 560;
  final viewY = dy / height * 390;
  final x = xMin + _clampMl9((viewX - 30) / 520, 0, 1) * (xMax - xMin);
  final y = yMax - _clampMl9((viewY - 12) / 350, 0, 1) * (yMax - yMin);
  return Ml9Point(id: id, x: x, y: y, label: label);
}

List<Ml9Point> moveMl9Point(List<Ml9Point> points, int id, double x, double y) {
  var found = false;
  final moved = [
    for (final point in points)
      if (point.id == id)
        () {
          found = true;
          return Ml9Point(id: point.id, x: x, y: y, label: point.label);
        }()
      else
        point,
  ];
  if (!found) throw ArgumentError.value(id, 'id', 'Point was not found.');
  return moved;
}

String labelMl9Dataset(Ml9Dataset dataset) => switch (dataset) {
  Ml9Dataset.separable => 'Separable classes',
  Ml9Dataset.overlap => 'Overlapping classes',
  Ml9Dataset.circles => 'Concentric circles',
};

String labelMl9Kernel(Ml9Kernel kernel) => switch (kernel) {
  Ml9Kernel.linear => 'Linear',
  Ml9Kernel.polynomial => 'Polynomial (degree 2)',
  Ml9Kernel.rbf => 'RBF',
};

String formatMl9Percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
