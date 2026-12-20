import 'dart:math' as math;

enum Sc4NetworkType { backpropagation, rbf }

class Sc4Weights {
  /// 3 hidden neurons x 2 input weights each.
  final List<List<double>> inputToHidden;
  final List<double> hiddenToOutput;
  final List<double> hiddenBias;
  final double outputBias;

  const Sc4Weights({
    required this.inputToHidden,
    required this.hiddenToOutput,
    required this.hiddenBias,
    required this.outputBias,
  });

  Sc4Weights copy() => Sc4Weights(
        inputToHidden: [for (final row in inputToHidden) List<double>.from(row)],
        hiddenToOutput: List<double>.from(hiddenToOutput),
        hiddenBias: List<double>.from(hiddenBias),
        outputBias: outputBias,
      );
}

class Sc4ForwardResult {
  final List<double> hiddenOutputs;
  final double output;
  final double error;
  final double loss; // 0.5 * (target - output)^2

  const Sc4ForwardResult({
    required this.hiddenOutputs,
    required this.output,
    required this.error,
    required this.loss,
  });
}

class Sc4StepResult {
  final Sc4Weights weights;
  final Sc4ForwardResult forward;
  final double outputGradient;
  final List<double> hiddenGradients;

  const Sc4StepResult({
    required this.weights,
    required this.forward,
    required this.outputGradient,
    required this.hiddenGradients,
  });
}

const List<double> sc4DefaultInputs = [0.8, 0.6];
const double sc4DefaultTarget = 0.9;

/// Centers for the 3-node RBF comparison network.
const List<List<double>> sc4RbfCenters = [
  [0.2, 0.2],
  [0.8, 0.6],
  [0.3, 0.8],
];

Sc4Weights sc4InitialWeights() => const Sc4Weights(
      inputToHidden: [
        [0.5, -0.3],
        [0.4, 0.6],
        [0.2, -0.1],
      ],
      hiddenToOutput: [0.7, -0.2, 0.5],
      hiddenBias: [0.1, -0.1, 0.0],
      outputBias: 0.0,
    );

double sc4Sigmoid(double x) {
  if (x >= 0) return 1.0 / (1.0 + math.exp(-x));
  final e = math.exp(x);
  return e / (1.0 + e);
}

double sc4Rbf(List<double> x, List<double> center, {double sigma = 0.5}) {
  final dx = x[0] - center[0];
  final dy = x[1] - center[1];
  return math.exp(-(dx * dx + dy * dy) / (2 * sigma * sigma));
}

Sc4ForwardResult sc4Forward({
  required Sc4NetworkType type,
  required Sc4Weights weights,
  required List<double> inputs,
  required double target,
}) {
  final hidden = <double>[];
  for (var i = 0; i < 3; i++) {
    if (type == Sc4NetworkType.backpropagation) {
      final net = inputs[0] * weights.inputToHidden[i][0] +
          inputs[1] * weights.inputToHidden[i][1] +
          weights.hiddenBias[i];
      hidden.add(sc4Sigmoid(net));
    } else {
      hidden.add(sc4Rbf(inputs, sc4RbfCenters[i]));
    }
  }

  var outNet = weights.outputBias;
  for (var i = 0; i < 3; i++) {
    outNet += hidden[i] * weights.hiddenToOutput[i];
  }
  final output = sc4Sigmoid(outNet);
  final err = target - output;
  return Sc4ForwardResult(
    hiddenOutputs: hidden,
    output: output,
    error: err,
    loss: 0.5 * err * err,
  );
}

Sc4StepResult sc4TrainStep({
  required Sc4NetworkType type,
  required Sc4Weights weights,
  required List<double> inputs,
  required double target,
  required double learningRate,
}) {
  final fwd = sc4Forward(
    type: type,
    weights: weights,
    inputs: inputs,
    target: target,
  );

  // Exact chain-rule derivative: dL/dnet_out = (target - y) * y * (1 - y)
  final outGrad = fwd.error * fwd.output * (1.0 - fwd.output);
  final hiddenGrads = <double>[];
  for (var i = 0; i < 3; i++) {
    final h = fwd.hiddenOutputs[i];
    hiddenGrads.add(
      type == Sc4NetworkType.backpropagation
          ? outGrad * weights.hiddenToOutput[i] * h * (1.0 - h)
          : 0.0,
    );
  }

  final next = weights.copy();
  for (var i = 0; i < 3; i++) {
    next.hiddenToOutput[i] += learningRate * outGrad * fwd.hiddenOutputs[i];
  }
  final nextOutBias = next.outputBias + learningRate * outGrad;

  if (type == Sc4NetworkType.backpropagation) {
    for (var i = 0; i < 3; i++) {
      next.inputToHidden[i][0] += learningRate * hiddenGrads[i] * inputs[0];
      next.inputToHidden[i][1] += learningRate * hiddenGrads[i] * inputs[1];
      next.hiddenBias[i] += learningRate * hiddenGrads[i];
    }
  }

  return Sc4StepResult(
    weights: Sc4Weights(
      inputToHidden: next.inputToHidden,
      hiddenToOutput: next.hiddenToOutput,
      hiddenBias: next.hiddenBias,
      outputBias: nextOutBias,
    ),
    forward: fwd,
    outputGradient: outGrad,
    hiddenGradients: hiddenGrads,
  );
}
