import 'dart:math' as math;

enum Dl1Activation { sigmoid, tanh, relu, leakyRelu, softmax }

extension Dl1ActivationLabel on Dl1Activation {
  String get label => switch (this) {
    Dl1Activation.sigmoid => 'Sigmoid',
    Dl1Activation.tanh => 'Tanh',
    Dl1Activation.relu => 'ReLU',
    Dl1Activation.leakyRelu => 'Leaky ReLU',
    Dl1Activation.softmax => 'Softmax',
  };
}

double dl1ActivationValue(Dl1Activation activation, double input) {
  if (!input.isFinite) throw ArgumentError.value(input, 'input');
  return switch (activation) {
    Dl1Activation.sigmoid => _sigmoid(input),
    Dl1Activation.tanh => _tanh(input),
    Dl1Activation.relu => math.max(0, input),
    Dl1Activation.leakyRelu => input >= 0 ? input : 0.01 * input,
    Dl1Activation.softmax => _sigmoid(input),
  };
}

double dl1ActivationDerivative(Dl1Activation activation, double input) {
  final output = dl1ActivationValue(activation, input);
  return switch (activation) {
    Dl1Activation.sigmoid => output * (1 - output),
    Dl1Activation.tanh => 1 - output * output,
    Dl1Activation.relu => input > 0 ? 1 : 0,
    Dl1Activation.leakyRelu => input >= 0 ? 1 : 0.01,
    Dl1Activation.softmax => output * (1 - output),
  };
}

List<({double x, double y})> dl1ActivationCurve(
  Dl1Activation activation, {
  double minimum = -5,
  double maximum = 5,
  int samples = 81,
}) {
  if (!minimum.isFinite ||
      !maximum.isFinite ||
      minimum >= maximum ||
      samples < 2) {
    throw ArgumentError('Expected finite bounds and at least two samples.');
  }
  final step = (maximum - minimum) / (samples - 1);
  return List.generate(samples, (index) {
    final x = minimum + index * step;
    return (x: x, y: dl1ActivationValue(activation, x));
  });
}

double dl1GradientAfterLayers(double derivative, int layers) {
  if (!derivative.isFinite || derivative < 0 || layers < 0) {
    throw ArgumentError('Derivative must be finite and non-negative.');
  }
  return math.pow(derivative, layers).toDouble();
}

double _sigmoid(double input) {
  if (input >= 0) {
    return 1 / (1 + math.exp(-input));
  }
  final expInput = math.exp(input);
  return expInput / (1 + expInput);
}

double _tanh(double input) {
  if (input >= 0) {
    final expNegative = math.exp(-2 * input);
    return (1 - expNegative) / (1 + expNegative);
  }
  final expPositive = math.exp(2 * input);
  return (expPositive - 1) / (expPositive + 1);
}
