import 'dart:math' as math;

enum Sc2Activation { step, sigmoid, tanh, relu, leakyRelu, softmax }

class Sc2ActivationMeta {
  final Sc2Activation kind;
  final String name;
  final String formula;
  final String derivativeFormula;
  final String description;

  const Sc2ActivationMeta({
    required this.kind,
    required this.name,
    required this.formula,
    required this.derivativeFormula,
    required this.description,
  });
}

const List<Sc2ActivationMeta> sc2Activations = [
  Sc2ActivationMeta(
    kind: Sc2Activation.step,
    name: 'Step',
    formula: 'f(x) = 0 if x < 0, otherwise 1',
    derivativeFormula: "f'(x) = 0 (undefined at x = 0)",
    description:
        'McCulloch-Pitts threshold activation producing binary output based on a sign test.',
  ),
  Sc2ActivationMeta(
    kind: Sc2Activation.sigmoid,
    name: 'Sigmoid',
    formula: 'f(x) = 1 / (1 + e⁻ˣ)',
    derivativeFormula: "f'(x) = f(x)(1 − f(x))",
    description:
        'Smooth S-shaped curve mapping real inputs into (0, 1); saturates at extremes (max derivative 0.25).',
  ),
  Sc2ActivationMeta(
    kind: Sc2Activation.tanh,
    name: 'Tanh',
    formula: 'f(x) = (eˣ − e⁻ˣ) / (eˣ + e⁻ˣ)',
    derivativeFormula: "f'(x) = 1 − f(x)²",
    description:
        'Zero-centered S-curve mapping inputs into (−1, 1); max derivative 1.0 at x = 0.',
  ),
  Sc2ActivationMeta(
    kind: Sc2Activation.relu,
    name: 'ReLU',
    formula: 'f(x) = max(0, x)',
    derivativeFormula: "f'(x) = 1 if x > 0, else 0",
    description:
        'Rectified Linear Unit: non-saturating for x > 0 and fast to compute; can suffer from dead neurons for x < 0.',
  ),
  Sc2ActivationMeta(
    kind: Sc2Activation.leakyRelu,
    name: 'Leaky ReLU',
    formula: 'f(x) = max(0.01x, x)',
    derivativeFormula: "f'(x) = 1 if x > 0, else 0.01",
    description:
        'ReLU variant keeping a small 0.01 slope for negative inputs to prevent dying neurons.',
  ),
  Sc2ActivationMeta(
    kind: Sc2Activation.softmax,
    name: 'Softmax',
    formula: 'softmax(xᵢ) = eˣⁱ / Σⱼ eˣʲ',
    derivativeFormula: '∂sᵢ/∂xⱼ = sᵢ(δᵢⱼ − sⱼ)',
    description:
        'Converts a logit vector into a normalized probability distribution summing to 1.',
  ),
];

double sc2Sigmoid(double x) {
  if (x >= 0) {
    return 1.0 / (1.0 + math.exp(-x));
  }
  final e = math.exp(x);
  return e / (1.0 + e);
}

double sc2Tanh(double x) {
  if (x > 20) return 1.0;
  if (x < -20) return -1.0;
  final e2x = math.exp(2 * x);
  return (e2x - 1) / (e2x + 1);
}

double sc2Activate(Sc2Activation kind, double x) {
  switch (kind) {
    case Sc2Activation.step:
      return x >= 0 ? 1.0 : 0.0;
    case Sc2Activation.sigmoid:
      return sc2Sigmoid(x);
    case Sc2Activation.tanh:
      return sc2Tanh(x);
    case Sc2Activation.relu:
      return x > 0 ? x : 0.0;
    case Sc2Activation.leakyRelu:
      return x > 0 ? x : 0.01 * x;
    case Sc2Activation.softmax:
      return sc2Sigmoid(x); // 1D curve matches sc2sim.tsx; vector view below
  }
}

double sc2Derivative(Sc2Activation kind, double x) {
  switch (kind) {
    case Sc2Activation.step:
      return 0.0;
    case Sc2Activation.sigmoid:
      final s = sc2Sigmoid(x);
      return s * (1.0 - s);
    case Sc2Activation.tanh:
      final t = sc2Tanh(x);
      return 1.0 - t * t;
    case Sc2Activation.relu:
      return x > 0 ? 1.0 : 0.0;
    case Sc2Activation.leakyRelu:
      return x > 0 ? 1.0 : 0.01;
    case Sc2Activation.softmax:
      final s = sc2Sigmoid(x);
      return s * (1.0 - s);
  }
}

/// Numerically stable Softmax over a vector of logits.
List<double> sc2SoftmaxVector(List<double> logits) {
  if (logits.isEmpty) return const [];
  final maxLogit = logits.reduce(math.max);
  final exps = [for (final z in logits) math.exp(z - maxLogit)];
  final sum = exps.fold<double>(0.0, (s, v) => s + v);
  return [for (final e in exps) e / sum];
}

Sc2ActivationMeta sc2MetaFor(Sc2Activation kind) =>
    sc2Activations.firstWhere((m) => m.kind == kind);
