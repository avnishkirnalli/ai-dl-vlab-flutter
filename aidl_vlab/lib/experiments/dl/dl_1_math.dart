import 'dart:math' as math;

enum Dl1Optimizer { sgd, momentum, rmsProp, adam }

extension Dl1OptimizerX on Dl1Optimizer {
  String get label => switch (this) {
    Dl1Optimizer.sgd => 'SGD',
    Dl1Optimizer.momentum => 'Momentum',
    Dl1Optimizer.rmsProp => 'RMSProp',
    Dl1Optimizer.adam => 'Adam',
  };
}

class Dl1Point {
  final double x;
  final double y;
  final double loss;

  const Dl1Point({required this.x, required this.y, required this.loss});
}

class Dl1Gradient {
  final double x;
  final double y;

  const Dl1Gradient(this.x, this.y);
}

double dl1Loss(double x, double y) =>
    0.5 * (x - 2) * (x - 2) +
    0.3 * (y + 1) * (y + 1) +
    0.12 * math.sin(2 * x) * math.cos(2 * y);

Dl1Gradient dl1Gradient(double x, double y) => Dl1Gradient(
  x - 2 + 0.24 * math.cos(2 * x) * math.cos(2 * y),
  0.6 * (y + 1) - 0.24 * math.sin(2 * x) * math.sin(2 * y),
);

List<Dl1Point> trainDl1({
  required Dl1Optimizer optimizer,
  required double learningRate,
  required int epochs,
}) {
  if (!learningRate.isFinite) {
    throw ArgumentError.value(learningRate, 'learningRate', 'Must be finite');
  }

  var x = -3.5;
  var y = 3.2;
  var velocityX = 0.0;
  var velocityY = 0.0;
  var squareX = 0.0;
  var squareY = 0.0;
  var momentX = 0.0;
  var momentY = 0.0;
  var varianceX = 0.0;
  var varianceY = 0.0;
  const beta1 = 0.9;
  const beta2 = 0.999;
  const epsilon = 1e-8;

  final points = <Dl1Point>[Dl1Point(x: x, y: y, loss: dl1Loss(x, y))];

  for (var t = 1; t <= epochs; t++) {
    final gradient = dl1Gradient(x, y);
    var updateX = gradient.x;
    var updateY = gradient.y;

    if (optimizer == Dl1Optimizer.momentum) {
      velocityX = 0.9 * velocityX + gradient.x;
      velocityY = 0.9 * velocityY + gradient.y;
      updateX = velocityX;
      updateY = velocityY;
    } else if (optimizer == Dl1Optimizer.rmsProp) {
      squareX = 0.9 * squareX + 0.1 * gradient.x * gradient.x;
      squareY = 0.9 * squareY + 0.1 * gradient.y * gradient.y;
      updateX = gradient.x / (math.sqrt(squareX) + epsilon);
      updateY = gradient.y / (math.sqrt(squareY) + epsilon);
    } else if (optimizer == Dl1Optimizer.adam) {
      momentX = beta1 * momentX + (1 - beta1) * gradient.x;
      momentY = beta1 * momentY + (1 - beta1) * gradient.y;
      varianceX = beta2 * varianceX + (1 - beta2) * gradient.x * gradient.x;
      varianceY = beta2 * varianceY + (1 - beta2) * gradient.y * gradient.y;
      final correctedMomentX = momentX / (1 - math.pow(beta1, t).toDouble());
      final correctedMomentY = momentY / (1 - math.pow(beta1, t).toDouble());
      final correctedVarianceX =
          varianceX / (1 - math.pow(beta2, t).toDouble());
      final correctedVarianceY =
          varianceY / (1 - math.pow(beta2, t).toDouble());
      updateX = correctedMomentX / (math.sqrt(correctedVarianceX) + epsilon);
      updateY = correctedMomentY / (math.sqrt(correctedVarianceY) + epsilon);
    }

    x = (x - learningRate * updateX).clamp(-5.0, 5.0);
    y = (y - learningRate * updateY).clamp(-5.0, 5.0);
    points.add(Dl1Point(x: x, y: y, loss: dl1Loss(x, y)));
  }

  return points;
}
