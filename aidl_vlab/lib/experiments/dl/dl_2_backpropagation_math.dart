import 'dart:math' as math;

enum Dl2Dataset { xor, and, or }

enum Dl2Activation { sigmoid, tanh, relu }

class Dl2Sample {
  const Dl2Sample(this.x1, this.x2, this.target);

  final double x1;
  final double x2;
  final double target;
}

class Dl2Network {
  const Dl2Network({
    required this.inputWeights,
    required this.hiddenBiases,
    required this.outputWeights,
    required this.outputBias,
  });

  final List<List<double>> inputWeights;
  final List<double> hiddenBiases;
  final List<double> outputWeights;
  final double outputBias;

  int get hiddenCount => hiddenBiases.length;
}

class Dl2ForwardPass {
  const Dl2ForwardPass({
    required this.hiddenInputs,
    required this.hiddenOutputs,
    required this.outputInput,
    required this.output,
  });

  final List<double> hiddenInputs;
  final List<double> hiddenOutputs;
  final double outputInput;
  final double output;
}

class Dl2Gradients {
  const Dl2Gradients({
    required this.outputDelta,
    required this.hiddenDeltas,
    required this.outputWeightGradients,
    required this.hiddenWeightGradients,
  });

  final double outputDelta;
  final List<double> hiddenDeltas;
  final List<double> outputWeightGradients;
  final List<List<double>> hiddenWeightGradients;
}

const Map<Dl2Dataset, List<Dl2Sample>> dl2Datasets = {
  Dl2Dataset.xor: [
    Dl2Sample(0, 0, 0),
    Dl2Sample(0, 1, 1),
    Dl2Sample(1, 0, 1),
    Dl2Sample(1, 1, 0),
  ],
  Dl2Dataset.and: [
    Dl2Sample(0, 0, 0),
    Dl2Sample(0, 1, 0),
    Dl2Sample(1, 0, 0),
    Dl2Sample(1, 1, 1),
  ],
  Dl2Dataset.or: [
    Dl2Sample(0, 0, 0),
    Dl2Sample(0, 1, 1),
    Dl2Sample(1, 0, 1),
    Dl2Sample(1, 1, 1),
  ],
};

extension Dl2DatasetLabel on Dl2Dataset {
  String get label => switch (this) {
    Dl2Dataset.xor => 'XOR',
    Dl2Dataset.and => 'AND',
    Dl2Dataset.or => 'OR',
  };
}

extension Dl2ActivationLabel on Dl2Activation {
  String get label => switch (this) {
    Dl2Activation.sigmoid => 'Sigmoid',
    Dl2Activation.tanh => 'Tanh',
    Dl2Activation.relu => 'ReLU',
  };
}

Dl2Network createDl2Network(int hiddenCount) {
  if (hiddenCount < 1 || hiddenCount > 8) {
    throw ArgumentError.value(hiddenCount, 'hiddenCount');
  }
  return Dl2Network(
    inputWeights: List.generate(
      hiddenCount,
      (index) => [0.35 + index * 0.13, -0.25 - index * 0.09],
    ),
    hiddenBiases: List.generate(hiddenCount, (index) => 0.1 - index * 0.04),
    outputWeights: List.generate(
      hiddenCount,
      (index) => index.isEven ? 0.4 : -0.35,
    ),
    outputBias: 0.05,
  );
}

Dl2ForwardPass dl2Forward(
  Dl2Network network,
  Dl2Sample sample,
  Dl2Activation activation,
) {
  _validateNetwork(network);
  final hiddenInputs = List.generate(network.hiddenCount, (index) {
    final weights = network.inputWeights[index];
    return weights[0] * sample.x1 +
        weights[1] * sample.x2 +
        network.hiddenBiases[index];
  });
  final hiddenOutputs = hiddenInputs
      .map((value) => _activate(value, activation))
      .toList(growable: false);
  final outputInput =
      network.outputBias +
      List.generate(
        network.hiddenCount,
        (index) => hiddenOutputs[index] * network.outputWeights[index],
      ).fold<double>(0, (sum, value) => sum + value);
  return Dl2ForwardPass(
    hiddenInputs: hiddenInputs,
    hiddenOutputs: hiddenOutputs,
    outputInput: outputInput,
    output: _sigmoid(outputInput),
  );
}

Dl2Gradients dl2Gradients(
  Dl2Network network,
  Dl2Sample sample,
  Dl2Activation activation,
) {
  final pass = dl2Forward(network, sample, activation);
  final outputDelta =
      (pass.output - sample.target) * pass.output * (1 - pass.output);
  final hiddenDeltas = List.generate(network.hiddenCount, (index) {
    return outputDelta *
        network.outputWeights[index] *
        _activationDerivative(
          pass.hiddenInputs[index],
          pass.hiddenOutputs[index],
          activation,
        );
  });
  return Dl2Gradients(
    outputDelta: outputDelta,
    hiddenDeltas: hiddenDeltas,
    outputWeightGradients: [
      for (final output in pass.hiddenOutputs) outputDelta * output,
    ],
    hiddenWeightGradients: [
      for (final delta in hiddenDeltas) [delta * sample.x1, delta * sample.x2],
    ],
  );
}

double dl2Loss(
  Dl2Network network,
  List<Dl2Sample> samples,
  Dl2Activation activation,
) {
  if (samples.isEmpty) throw ArgumentError.value(samples, 'samples');
  return samples
          .map((sample) {
            final error =
                dl2Forward(network, sample, activation).output - sample.target;
            return 0.5 * error * error;
          })
          .fold<double>(0, (sum, loss) => sum + loss) /
      samples.length;
}

Dl2Network trainDl2Epoch(
  Dl2Network network,
  List<Dl2Sample> samples,
  Dl2Activation activation,
  double learningRate,
) {
  if (samples.isEmpty) throw ArgumentError.value(samples, 'samples');
  if (!learningRate.isFinite || learningRate <= 0 || learningRate > 2) {
    throw ArgumentError.value(learningRate, 'learningRate');
  }
  _validateNetwork(network);
  var weights = network.inputWeights
      .map((row) => List<double>.of(row))
      .toList();
  var hiddenBiases = List<double>.of(network.hiddenBiases);
  var outputWeights = List<double>.of(network.outputWeights);
  var outputBias = network.outputBias;

  for (final sample in samples) {
    final current = Dl2Network(
      inputWeights: weights,
      hiddenBiases: hiddenBiases,
      outputWeights: outputWeights,
      outputBias: outputBias,
    );
    final gradients = dl2Gradients(current, sample, activation);
    outputWeights = [
      for (var index = 0; index < outputWeights.length; index++)
        outputWeights[index] -
            learningRate * gradients.outputWeightGradients[index],
    ];
    outputBias -= learningRate * gradients.outputDelta;
    weights = [
      for (var index = 0; index < weights.length; index++)
        [
          for (var coordinate = 0; coordinate < 2; coordinate++)
            weights[index][coordinate] -
                learningRate *
                    gradients.hiddenWeightGradients[index][coordinate],
        ],
    ];
    hiddenBiases = [
      for (var index = 0; index < hiddenBiases.length; index++)
        hiddenBiases[index] - learningRate * gradients.hiddenDeltas[index],
    ];
  }
  return Dl2Network(
    inputWeights: weights,
    hiddenBiases: hiddenBiases,
    outputWeights: outputWeights,
    outputBias: outputBias,
  );
}

double _activate(double value, Dl2Activation activation) =>
    switch (activation) {
      Dl2Activation.sigmoid => _sigmoid(value),
      Dl2Activation.tanh => _tanh(value),
      Dl2Activation.relu => math.max(0, value),
    };

double _activationDerivative(
  double input,
  double output,
  Dl2Activation activation,
) => switch (activation) {
  Dl2Activation.sigmoid => output * (1 - output),
  Dl2Activation.tanh => 1 - output * output,
  Dl2Activation.relu => input > 0 ? 1 : 0,
};

double _sigmoid(double value) {
  final bounded = value.clamp(-30.0, 30.0);
  return 1 / (1 + math.exp(-bounded));
}

double _tanh(double value) {
  if (value >= 0) {
    final expNegative = math.exp(-2 * value);
    return (1 - expNegative) / (1 + expNegative);
  }
  final expPositive = math.exp(2 * value);
  return (expPositive - 1) / (expPositive + 1);
}

void _validateNetwork(Dl2Network network) {
  final count = network.hiddenCount;
  if (count < 1 ||
      network.inputWeights.length != count ||
      network.outputWeights.length != count ||
      network.inputWeights.any((weights) => weights.length != 2)) {
    throw ArgumentError('Network dimensions are inconsistent.');
  }
}
