/// Logic gates supported by the SC-1 McCulloch-Pitts neuron simulator.
enum Sc1LogicGate { and, or, not, nand, nor, xor }

/// Weight and threshold configuration matching `sc1sim.tsx`.
class Sc1GateConfig {
  final String label;
  final double threshold;
  final List<double> weights;
  final bool linearlySeparable;
  final String note;

  const Sc1GateConfig({
    required this.label,
    required this.threshold,
    required this.weights,
    this.linearlySeparable = true,
    this.note = '',
  });
}

/// One row of the generated McCulloch-Pitts truth table.
class Sc1TruthRow {
  final List<int> inputs;
  final double weightedSum;
  final int actual;
  final int? expected;

  const Sc1TruthRow({
    required this.inputs,
    required this.weightedSum,
    required this.actual,
    this.expected,
  });

  bool? get correct => expected == null ? null : actual == expected;
}

/// Exact gate presets from `AI-DL-Virtual-Lab/components/simulations/sc1/sc1sim.tsx`.
const Map<Sc1LogicGate, Sc1GateConfig> sc1GateConfigs = {
  Sc1LogicGate.and: Sc1GateConfig(
    label: 'AND',
    threshold: 2.0,
    weights: [1.0, 1.0],
    note: 'Fires 1 only when both inputs are 1 (1+1 >= 2).',
  ),
  Sc1LogicGate.or: Sc1GateConfig(
    label: 'OR',
    threshold: 1.0,
    weights: [1.0, 1.0],
    note: 'Fires 1 when at least one input is 1.',
  ),
  Sc1LogicGate.not: Sc1GateConfig(
    label: 'NOT',
    threshold: 0.5,
    weights: [-1.0],
    note: 'Inhibitory weight -1 flips the single binary input (0 >= 0.5 is false? Adjust θ ≤ 0 for exact NOT).',
  ),
  Sc1LogicGate.nand: Sc1GateConfig(
    label: 'NAND',
    threshold: 2.0,
    weights: [-1.0, -1.0],
    note: 'Website preset (w = [-1, -1], θ = 2). Try θ = -1.5 for exact NAND!',
  ),
  Sc1LogicGate.nor: Sc1GateConfig(
    label: 'NOR',
    threshold: 1.0,
    weights: [-1.0, -1.0],
    note: 'Website preset (w = [-1, -1], θ = 1). Try θ = -0.5 for exact NOR!',
  ),
  Sc1LogicGate.xor: Sc1GateConfig(
    label: 'XOR',
    threshold: 1.5,
    weights: [1.0, 1.0],
    linearlySeparable: false,
    note: 'XOR is NOT linearly separable — no single MP-Neuron can match all 4 rows.',
  ),
};

double sc1WeightedSum(List<int> inputs, List<double> weights) {
  var sum = 0.0;
  final n = inputs.length < weights.length ? inputs.length : weights.length;
  for (var i = 0; i < n; i++) {
    sum += inputs[i] * weights[i];
  }
  return sum;
}

int sc1Evaluate(List<int> inputs, List<double> weights, double threshold) {
  return sc1WeightedSum(inputs, weights) >= threshold ? 1 : 0;
}

int sc1ExpectedGateOutput(List<int> inputs, Sc1LogicGate gate) {
  switch (gate) {
    case Sc1LogicGate.and:
      return inputs.every((i) => i == 1) ? 1 : 0;
    case Sc1LogicGate.or:
      return inputs.any((i) => i == 1) ? 1 : 0;
    case Sc1LogicGate.not:
      return inputs.isNotEmpty && inputs[0] == 0 ? 1 : 0;
    case Sc1LogicGate.nand:
      return inputs.every((i) => i == 1) ? 0 : 1;
    case Sc1LogicGate.nor:
      return inputs.any((i) => i == 1) ? 0 : 1;
    case Sc1LogicGate.xor:
      return inputs.where((i) => i == 1).length % 2 == 1 ? 1 : 0;
  }
}

List<Sc1TruthRow> sc1GenerateTruthTable({
  required List<double> weights,
  required double threshold,
  Sc1LogicGate? targetGate,
}) {
  final numInputs = weights.length;
  final combinations = 1 << numInputs;
  final rows = <Sc1TruthRow>[];

  for (var i = 0; i < combinations; i++) {
    final pattern = <int>[
      for (var j = numInputs - 1; j >= 0; j--) (i >> j) & 1,
    ];
    final sum = sc1WeightedSum(pattern, weights);
    final actual = sum >= threshold ? 1 : 0;
    final expected =
        targetGate == null ? null : sc1ExpectedGateOutput(pattern, targetGate);
    rows.add(
      Sc1TruthRow(
        inputs: pattern,
        weightedSum: sum,
        actual: actual,
        expected: expected,
      ),
    );
  }
  return rows;
}
