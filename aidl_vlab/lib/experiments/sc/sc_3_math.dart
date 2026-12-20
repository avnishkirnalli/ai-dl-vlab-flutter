enum Sc3Algorithm { perceptron, adaline }

class Sc3DataPoint {
  final double x1;
  final double x2;
  final int label; // +1 or -1

  const Sc3DataPoint({
    required this.x1,
    required this.x2,
    required this.label,
  });
}

class Sc3EpochRecord {
  final int epoch;
  final List<double> weights; // [w1, w2, b]
  final double totalError;
  final int misclassified;

  const Sc3EpochRecord({
    required this.epoch,
    required this.weights,
    required this.totalError,
    required this.misclassified,
  });
}

/// Exact sample linearly-separable dataset from `sc3sim.tsx`.
const List<Sc3DataPoint> sc3Dataset = [
  Sc3DataPoint(x1: 0.5, x2: 1.5, label: 1),
  Sc3DataPoint(x1: 1.0, x2: 2.0, label: 1),
  Sc3DataPoint(x1: 1.5, x2: 1.0, label: 1),
  Sc3DataPoint(x1: 2.0, x2: 2.5, label: 1),
  Sc3DataPoint(x1: 0.5, x2: 0.5, label: -1),
  Sc3DataPoint(x1: 1.0, x2: 0.3, label: -1),
  Sc3DataPoint(x1: 1.5, x2: 0.2, label: -1),
  Sc3DataPoint(x1: 2.0, x2: 0.5, label: -1),
];

const List<double> sc3InitialWeights = [0.5, 0.5, 0.0];

double sc3NetInput(double x1, double x2, List<double> w) =>
    w[0] * x1 + w[1] * x2 + w[2];

double sc3Activate(Sc3Algorithm algo, double net) =>
    algo == Sc3Algorithm.perceptron ? (net >= 0 ? 1.0 : -1.0) : net;

int sc3Classify(double x1, double x2, List<double> w) =>
    sc3NetInput(x1, x2, w) >= 0 ? 1 : -1;

int sc3CountMisclassified(List<Sc3DataPoint> data, List<double> w) {
  var wrong = 0;
  for (final p in data) {
    if (sc3Classify(p.x1, p.x2, w) != p.label) wrong++;
  }
  return wrong;
}

/// Runs one epoch over [data] matching `trainOneEpoch` in `sc3sim.tsx`.
({List<double> weights, double totalError, int misclassified}) sc3TrainEpoch({
  required Sc3Algorithm algorithm,
  required List<Sc3DataPoint> data,
  required List<double> weights,
  required double learningRate,
}) {
  final w = List<double>.from(weights);
  var totalError = 0.0;

  for (final point in data) {
    final net = sc3NetInput(point.x1, point.x2, w);
    final output = sc3Activate(algorithm, net);
    final error = point.label - output;

    if (algorithm == Sc3Algorithm.perceptron) {
      if (error != 0) {
        w[0] += learningRate * error * point.x1;
        w[1] += learningRate * error * point.x2;
        w[2] += learningRate * error;
      }
    } else {
      w[0] += learningRate * error * point.x1;
      w[1] += learningRate * error * point.x2;
      w[2] += learningRate * error;
    }

    totalError += error.abs();
  }

  return (
    weights: w,
    totalError: totalError,
    misclassified: sc3CountMisclassified(data, w),
  );
}

/// Decision boundary endpoints on x1 in [0, 3], or null if w2 ≈ 0.
({double x1Start, double x2Start, double x1End, double x2End})?
    sc3DecisionBoundary(List<double> w) {
  if (w[1].abs() < 1e-9) return null;
  const x1Start = 0.0;
  const x1End = 3.0;
  return (
    x1Start: x1Start,
    x2Start: -(w[0] * x1Start + w[2]) / w[1],
    x1End: x1End,
    x2End: -(w[0] * x1End + w[2]) / w[1],
  );
}
