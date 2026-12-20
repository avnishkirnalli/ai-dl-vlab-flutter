import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'sc_1_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Sc1Simulation();

/// SC-1 — Independent experiment unit.
const Experiment sc1Experiment = Experiment(
  id: 16,
  code: 'SC-1',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-1-mcculloch-pitts-neuron-and-perceptron-learning',
  title: 'McCulloch-Pitts Neuron and Perceptron Learning',
  tagline: 'Threshold logic gates and linear separability',
  level: 'Beginner',
  topic: 'Soft Computing',
  minutes: 20,
  icon: Icons.memory_rounded,
  gradient: [Color(0xFFF4511E), Color(0xFFBF360C)],
  aim: 'Build McCulloch-Pitts threshold logic gates and inspect weighted summation, inhibitory weights, truth tables, and the XOR linear separability limit.',
  outcomes: [
    'Implement AND, OR, and NOT using McCulloch-Pitts weights and thresholds',
    'Trace step-by-step signal flow from inputs to threshold firing',
    'Explain geometrically why a single MP-Neuron cannot solve XOR',
  ],
  prerequisites: ['MA-1'],
  unlocks: ['SC-2'],
  glossary: [
    GlossaryTerm('McCulloch-Pitts Neuron', 'Binary threshold unit firing 1 when weighted inputs reach threshold theta.'),
    GlossaryTerm('Perceptron Rule', 'Error-driven update w <- w + eta*(y - y_hat)*x converging on separable data.'),
    GlossaryTerm('Linear Separability', 'Property where two classes can be divided by a single hyperplane.'),
    GlossaryTerm('Bias Threshold', 'Additive offset shifting the separating hyperplane away from the origin.'),
  ],
  theory: [
    TheorySection(
      'The McCulloch-Pitts (MP) Neuron Model',
      'Proposed by Warren McCulloch and Walter Pitts in 1943, the MP-Neuron is the earliest mathematical model of a biological neuron. Binary inputs x_i in {0, 1} are multiplied by synaptic weights w_i, summed together, and compared against a fixed firing threshold theta.',
      equation: 's = sum_{i=1}^{n} w_i * x_i\ny = 1  if s >= theta,   else  y = 0',
      equationCaption: 'Positive weights excite the neuron; negative weights inhibit firing.',
    ),
    TheorySection(
      'Implementing Boolean Logic Gates',
      'Linearly separable Boolean gates can be implemented by picking appropriate weights and threshold theta. For AND with two inputs, w = [1, 1] and theta = 2 ensures only (1, 1) fires. For OR, w = [1, 1] and theta = 1 fires whenever at least one input is 1. Using negative (inhibitory) weights enables NOT, NAND, and NOR.',
      equation: 'AND: w = [1, 1], theta = 2    |    OR: w = [1, 1], theta = 1\nNAND: w = [-1, -1], theta = -1.5    |    NOR: w = [-1, -1], theta = -0.5',
      equationCaption: 'The threshold shifts the linear decision boundary w·x = theta.',
    ),
    TheorySection(
      'Linear Separability & the XOR Limitation',
      'A single MP-Neuron divides the input space along a single straight line (or hyperplane). Because the true outputs of XOR — (0, 1) and (1, 0) — lie on opposite diagonals from the false outputs (0, 0) and (1, 1), no single straight line can separate them. Solving XOR requires a multi-layer network.',
    ),
    TheorySection(
      'From Fixed Thresholds to Learning',
      'Classic MP-Neurons require hand-crafted weights and thresholds. Later models such as the Rosenblatt Perceptron and ADALINE automate weight tuning from labeled examples, laying the foundation for modern deep neural networks.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'In Logic Gate Builder mode, select AND and inspect weights [1, 1], threshold 2.0, and the Truth Table.',
      'All 4 rows match AND because only (1, 1) reaches weighted sum 2.0 >= 2.0.',
    ),
    ProcedureStep(
      'Tap Run (or Step repeatedly) to animate signal flow through the MP-Neuron diagram.',
      'Trace each stage: inputs, weighted edges, summation Σ, threshold check, and binary output y.',
    ),
    ProcedureStep(
      'Select NOT, NAND, and NOR presets, then tune the Threshold (θ) slider below 0.',
      'Verify that exact NOT (θ = 0), NAND (θ = -1.5), and NOR (θ = -0.5) achieve 100% truth-table accuracy.',
    ),
    ProcedureStep(
      'Select XOR and try adjusting w1, w2, and θ.',
      'Observe that at most 3 of 4 rows can match simultaneously — confirming XOR is not linearly separable.',
    ),
    ProcedureStep(
      'Switch to Manual Mode, set Number of Inputs to 3 or 4, and toggle individual input pills.',
      'Verify the truth table grows to 2^n rows and tracks Σ w·x in real time.',
    ),
  ],
  preTest: [
    Question(
      'Who introduced the first binary threshold mathematical model of a neuron in 1943?',
      ['Hinton and LeCun', 'McCulloch and Pitts', 'Box and Jenkins', 'Bayes and Laplace'],
      1,
      'Warren McCulloch and Walter Pitts introduced the MP-Neuron in 1943.',
    ),
    Question(
      'What are the valid output values of a standard McCulloch-Pitts neuron?',
      ['Any real number', 'Only 0 or 1', 'Only -1 or +1', 'Between 0 and 1 continuously'],
      1,
      'An MP-Neuron uses a hard binary threshold returning either 0 (off) or 1 (firing).',
    ),
    Question(
      'For w = [1, 1] and theta = 2, what is the output for input x = [1, 0]?',
      ['0', '1', '2', '0.5'],
      0,
      'Weighted sum s = 1(1) + 1(0) = 1 < 2, so the neuron outputs 0.',
    ),
    Question(
      'Which role does a negative synaptic weight play in an MP-Neuron?',
      ['It multiplies the threshold', 'It acts as an inhibitory input lowering the weighted sum', 'It makes the output continuous', 'It disables the neuron permanently'],
      1,
      'Negative weights subtract from Σ w·x, inhibiting firing when the input is 1.',
    ),
    Question(
      'How many rows are in the truth table of a 3-input binary MP-Neuron?',
      ['3', '6', '8', '9'],
      2,
      'With 3 binary inputs, there are 2^3 = 8 possible input patterns.',
    ),
  ],
  postTest: [
    Question(
      'Which weights and threshold implement a 2-input OR gate?',
      ['w = [1, 1], theta = 2', 'w = [1, 1], theta = 1', 'w = [-1, -1], theta = 1', 'w = [0, 0], theta = 1'],
      1,
      'With w = [1, 1] and theta = 1, any input with at least one 1 gives sum >= 1.',
    ),
    Question(
      'Why can a single McCulloch-Pitts neuron NOT perfectly compute 2-input XOR?',
      ['XOR has 3 inputs', 'XOR is not linearly separable by a single straight line', 'MP-Neurons cannot use integer weights', 'Threshold must be zero'],
      1,
      'No single hyperplane separates {(0,1), (1,0)} from {(0,0), (1,1)}.',
    ),
    Question(
      'With w = [-1, -1], which threshold yields an exact 2-input NAND gate?',
      ['2.0', '1.0', '-0.5', '-1.5'],
      3,
      'For (1,1), sum = -2 < -1.5 (output 0); for all other rows, sum is 0 or -1 >= -1.5 (output 1).',
    ),
    Question(
      'With w = [-1, -1], which threshold yields an exact 2-input NOR gate?',
      ['2.0', '1.0', '-0.5', '-1.5'],
      2,
      'Only (0,0) gives sum = 0 >= -0.5 (output 1); all other rows give -1 or -2 < -0.5 (output 0).',
    ),
    Question(
      'For a single-input NOT gate with w = [-1], what output does theta = 0 produce for x = 0 and x = 1?',
      ['0 and 0', '1 and 0', '0 and 1', '1 and 1'],
      1,
      'At x = 0, sum = 0 >= 0 -> 1; at x = 1, sum = -1 < 0 -> 0.',
    ),
    Question(
      'What is the maximum number of XOR truth-table rows a single MP-Neuron can match?',
      ['1 out of 4', '2 out of 4', '3 out of 4', '4 out of 4'],
      2,
      'Any linear boundary misclassifies at least 1 corner of the XOR square.',
    ),
    Question(
      'What geometric object does the equation w1*x1 + w2*x2 = theta define in 2D?',
      ['A circle', 'A parabola', 'A straight line (decision boundary)', 'A sine wave'],
      2,
      'Linear weighted sums equal to a constant define a line in 2D (hyperplane in higher dimensions).',
    ),
    Question(
      'How can XOR be solved using McCulloch-Pitts neurons?',
      ['Increase the threshold to 10', 'Combine multiple MP-Neurons across hidden and output layers', 'Remove all weights', 'Use only negative weights'],
      1,
      'A multi-layer network (e.g. combining OR, NAND, and AND) separates XOR cleanly.',
    ),
    Question(
      'If x = [1, 1, 0, 1] and w = [1, 0.5, -1, 1], what is the weighted sum Σ w·x?',
      ['1.5', '2.0', '2.5', '3.5'],
      2,
      '1(1) + 0.5(1) + (-1)(0) + 1(1) = 2.5.',
    ),
    Question(
      'How many rows are in the truth table when a manual MP-Neuron has n = 4 binary inputs?',
      ['4', '8', '12', '16'],
      3,
      'There are 2^4 = 16 binary combinations.',
    ),
  ],
  references: [
    Reference(
      'A Logical Calculus of the Ideas Immanent in Nervous Activity',
      'W. S. McCulloch & W. Pitts (1943) — Bulletin of Mathematical Biophysics, 5, 115-133',
    ),
    Reference(
      'Fundamentals of Neural Networks',
      'Laurene Fausett (1994) — Prentice Hall',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: SC-1 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
