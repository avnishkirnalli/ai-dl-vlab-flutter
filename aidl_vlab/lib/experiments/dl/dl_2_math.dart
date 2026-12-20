import 'dart:math' as math;

enum Dl2Regularization { none, l1, l2 }

extension Dl2RegularizationX on Dl2Regularization {
  String get label => switch (this) {
    Dl2Regularization.none => 'None',
    Dl2Regularization.l1 => 'L1 Regularization',
    Dl2Regularization.l2 => 'L2 Regularization',
  };

  String get shortLabel => switch (this) {
    Dl2Regularization.none => 'NONE',
    Dl2Regularization.l1 => 'L1',
    Dl2Regularization.l2 => 'L2',
  };
}

class Dl2Point {
  final double x;
  final double y;

  const Dl2Point(this.x, this.y);
}

class Dl2Dataset {
  final List<Dl2Point> train;
  final List<Dl2Point> validation;

  const Dl2Dataset({required this.train, required this.validation});
}

class Dl2Snapshot {
  final int epoch;
  final double trainLoss;
  final double validationLoss;
  final List<double> weights;

  const Dl2Snapshot({
    required this.epoch,
    required this.trainLoss,
    required this.validationLoss,
    required this.weights,
  });
}

class _SeededRandom {
  int _value;

  _SeededRandom(int seed)
    : _value = seed % 2147483647 == 0 ? 1 : seed % 2147483647;

  double next() {
    _value = (_value * 16807) % 2147483647;
    return (_value - 1) / 2147483646;
  }
}

Dl2Dataset createDl2Dataset({int seed = 42}) {
  final random = _SeededRandom(seed);
  final points = <Dl2Point>[];

  for (var i = 0; i < 70; i++) {
    final x = -1 + (2 * i) / 69;
    final noise = (random.next() - 0.5) * 0.28;
    final y = math.sin(x * math.pi * 1.3) * 0.65 + noise;
    points.add(Dl2Point(x, y));
  }

  points.sort((_, _) => random.next().compareTo(0.5));
  return Dl2Dataset(
    train: List.unmodifiable(points.take(50)),
    validation: List.unmodifiable(points.skip(50)),
  );
}

double dl2Predict(List<double> weights, double x) {
  var prediction = 0.0;
  for (var index = 0; index < weights.length; index++) {
    prediction += weights[index] * math.pow(x, index).toDouble();
  }
  return prediction;
}

double dl2CalculateLoss({
  required List<double> weights,
  required List<Dl2Point> points,
  required Dl2Regularization regularization,
  required double lambda,
}) {
  if (points.isEmpty) {
    throw ArgumentError.value(points, 'points', 'Must not be empty');
  }

  final dataLoss =
      points.fold<double>(0, (sum, point) {
        final error = dl2Predict(weights, point.x) - point.y;
        return sum + error * error;
      }) /
      points.length;

  var penalty = 0.0;
  for (final weight in weights.skip(1)) {
    switch (regularization) {
      case Dl2Regularization.none:
        break;
      case Dl2Regularization.l1:
        penalty += weight.abs();
      case Dl2Regularization.l2:
        penalty += weight * weight;
    }
  }
  return dataLoss + lambda * penalty;
}

List<Dl2Snapshot> trainDl2Model({
  required int degree,
  required Dl2Regularization regularization,
  required double lambda,
  required Dl2Dataset dataset,
  int totalEpochs = 300,
  double learningRate = 0.025,
}) {
  if (degree < 0) {
    throw ArgumentError.value(degree, 'degree', 'Must not be negative');
  }
  if (!lambda.isFinite || lambda < 0) {
    throw ArgumentError.value(
      lambda,
      'lambda',
      'Must be finite and nonnegative',
    );
  }
  if (!learningRate.isFinite || learningRate < 0) {
    throw ArgumentError.value(
      learningRate,
      'learningRate',
      'Must be finite and nonnegative',
    );
  }
  if (totalEpochs < 0) {
    throw ArgumentError.value(
      totalEpochs,
      'totalEpochs',
      'Must not be negative',
    );
  }
  if (dataset.train.isEmpty || dataset.validation.isEmpty) {
    throw ArgumentError('Training and validation data must not be empty');
  }

  var weights = List<double>.generate(
    degree + 1,
    (index) => index == 0 ? 0 : 0.01,
  );
  final snapshots = <Dl2Snapshot>[];

  for (var epoch = 0; epoch <= totalEpochs; epoch++) {
    final trainLoss = dl2CalculateLoss(
      weights: weights,
      points: dataset.train,
      regularization: regularization,
      lambda: lambda,
    );
    final validationLoss = dl2CalculateLoss(
      weights: weights,
      points: dataset.validation,
      regularization: regularization,
      lambda: lambda,
    );
    if (epoch % 2 == 0 || epoch == totalEpochs) {
      snapshots.add(
        Dl2Snapshot(
          epoch: epoch,
          trainLoss: trainLoss,
          validationLoss: validationLoss,
          weights: List.unmodifiable(weights),
        ),
      );
    }

    final gradients = List<double>.generate(weights.length, (index) {
      var gradient = 0.0;
      for (final point in dataset.train) {
        final error = dl2Predict(weights, point.x) - point.y;
        gradient +=
            (2 / dataset.train.length) *
            error *
            math.pow(point.x, index).toDouble();
      }

      if (index > 0 && regularization == Dl2Regularization.l1) {
        gradient += lambda * weights[index].sign;
      }
      if (index > 0 && regularization == Dl2Regularization.l2) {
        gradient += 2 * lambda * weights[index];
      }
      return gradient;
    });

    weights = List<double>.generate(
      weights.length,
      (index) => weights[index] - learningRate * gradients[index],
    );
  }

  return List.unmodifiable(snapshots);
}
