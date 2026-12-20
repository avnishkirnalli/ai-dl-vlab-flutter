import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'sc_4_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Sc4Simulation();

/// SC-4 — Independent experiment unit.
const Experiment sc4Experiment = Experiment(
  id: 19,
  code: 'SC-4',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-4-neural-network-training-and-backpropagation',
  title: 'Neural Network Training and Backpropagation',
  tagline: 'Trace forward/backward passes and compare MLP vs RBF',
  level: 'Intermediate',
  topic: 'Soft Computing',
  minutes: 30,
  icon: Icons.account_tree_rounded,
  gradient: [Color(0xFFE65100), Color(0xFFBF360C)],
  aim: 'Train and inspect a 2 -> 3 -> 1 MLP with exact chain-rule backpropagation and compare it against a Gaussian Radial Basis Function (RBF) network.',
  outcomes: [
    'Trace forward pre-activations and sigmoid activations through a 2 -> 3 -> 1 network',
    'Compute output and hidden layer deltas via chain-rule backpropagation',
    'Contrast MLP global weighted-sum hidden units with localized Gaussian RBF units',
  ],
  prerequisites: ['MA-3', 'SC-2', 'SC-3'],
  unlocks: ['SC-6', 'DL-1', 'DL-2', 'DL-3', 'DL-4', 'DL-5', 'DL-7', 'AI-5'],
  glossary: [
    GlossaryTerm('Hidden Layer', 'Intermediate neuron layer creating non-linear feature combinations.'),
    GlossaryTerm('Backpropagation', 'Reverse-mode chain rule computing dL/dW for every weight in one backward pass.'),
    GlossaryTerm('Decision Boundary', 'Input-space contour where predicted class probability equals 0.5.'),
    GlossaryTerm('Epoch', 'One complete pass of gradient updates over all training examples.'),
  ],
  theory: [
    TheorySection(
      'Forward Pass in a 2 → 3 → 1 MLP',
      'Each hidden neuron forms a weighted sum of inputs plus bias and applies sigmoid activation h_j = sigma(w_j·x + b_j). The output neuron combines hidden activations linearly with bias and applies sigmoid again to predict y.',
      equation: 'h_j = sigma(x1*w_j1 + x2*w_j2 + b_j)\ny = sigma(sum_j h_j*v_j + b_out)',
      equationCaption: 'The forward pass caches h_j and y so the backward pass can reuse them directly.',
    ),
    TheorySection(
      'Chain-Rule Backpropagation',
      'With squared-error loss L = 0.5 * (t - y)^2, the output delta multiplies prediction error e = t - y by the sigmoid derivative y*(1 - y). Hidden deltas propagate delta_out backward through outgoing weights v_j and multiply by h_j*(1 - h_j).',
      equation: 'delta_out = (t - y) * y * (1 - y)\ndelta_j = delta_out * v_j * h_j * (1 - h_j)\nw <- w + eta * delta * input',
      equationCaption: 'Every weight adjusts proportionally to its local delta and incoming activation.',
    ),
    TheorySection(
      'Radial Basis Function (RBF) Hidden Units',
      'Instead of global hyperplanes, an RBF hidden neuron computes a localized Gaussian bell curve centered at prototype c_j. Inputs close to center c_j yield activation near 1; distant inputs decay toward 0. Only the output weights need to be updated when centers are fixed.',
      equation: 'phi_j(x) = exp(-||x - c_j||^2 / (2 * sigma^2))',
      equationCaption: 'RBF networks excel at smooth local interpolation around prototype centers.',
    ),
    TheorySection(
      'Convergence & Learning Rate Trade-Offs',
      'A moderate learning rate eta steadily drives loss ½(t - y)^2 toward zero. Larger eta speeds up early steps; tiny eta takes many epochs. Because sigmoid derivatives are at most 0.25, errors shrink rapidly when propagated through deep sigmoid stacks.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Keep Backpropagation (MLP) selected with default inputs (0.8, 0.6) and target 0.90.',
      'Inspect the initial network diagram, output y, error, and loss ½e².',
    ),
    ProcedureStep(
      'Tap Train Step once and inspect the Hidden Layer Values & Gradients table.',
      'Verify δ_out is positive (since target > y) and output weights v_j increase.',
    ),
    ProcedureStep(
      'Tap Run 20 (or adjust η to 0.50) and observe the Training Loss curve.',
      'Loss drops smoothly toward 0 as y converges toward the target 0.90.',
    ),
    ProcedureStep(
      'Switch to RBF Network and tap Train Step and Run 20.',
      'Notice the hidden activations φ_j depend only on distance to RBF centers, so δ_h is 0 while output weights adapt.',
    ),
    ProcedureStep(
      'Slide Input x₁ and x₂ in RBF mode to see how activations spike near (0.8, 0.6) and fade away farther out.',
      'Contrast this local response against the global monotonic response of MLP sigmoid units.',
    ),
  ],
  preTest: [
    Question(
      'What calculus rule powers backpropagation through multiple neural network layers?',
      ['Product rule only', 'Chain rule', 'L\'Hopital\'s rule', 'Integration by parts'],
      1,
      'Backpropagation is reverse-mode application of the multivariable chain rule.',
    ),
    Question(
      'In a 2 -> 3 -> 1 MLP, how many hidden-layer neurons are there?',
      ['1', '2', '3', '6'],
      2,
      'The middle number specifies 3 hidden neurons.',
    ),
    Question(
      'For a sigmoid output y = sigma(z), what is the derivative dy/dz?',
      ['y * (1 - y)', 'y^2', '1 - y', 'y / 2'],
      0,
      'Sigmoid satisfies the identity sigma\'(z) = sigma(z) * (1 - sigma(z)).',
    ),
    Question(
      'What measures the similarity between input x and prototype center c in a Gaussian RBF neuron?',
      ['Cross product', 'Euclidean distance ||x - c||', 'Determinant', 'Modulo'],
      1,
      'Gaussian RBF computes exp(-||x - c||^2 / (2 * sigma^2)).',
    ),
    Question(
      'When target t = 0.90 and output y = 0.70, what is the squared-error loss L = 0.5 * (t - y)^2?',
      ['0.02', '0.04', '0.20', '0.40'],
      0,
      'L = 0.5 * (0.20)^2 = 0.5 * 0.04 = 0.02.',
    ),
  ],
  postTest: [
    Question(
      'Using e = t - y = 0.2 and y = 0.5, what is the output delta delta_out = e * y * (1 - y)?',
      ['0.02', '0.05', '0.10', '0.20'],
      1,
      '0.2 * 0.5 * 0.5 = 0.05.',
    ),
    Question(
      'How is the hidden delta delta_j computed from output delta delta_out in a sigmoid MLP?',
      ['delta_out + v_j', 'delta_out * v_j * h_j * (1 - h_j)', 'delta_out / h_j', 'v_j * x1'],
      1,
      'Multiply downstream delta by outgoing weight v_j and the local sigmoid derivative h_j*(1 - h_j).',
    ),
    Question(
      'Why does the 1/2 factor appear in L = 0.5 * (t - y)^2?',
      ['It halves the number of epochs', 'It cancels the exponent 2 when differentiating with respect to y', 'It makes loss negative', 'It replaces the learning rate'],
      1,
      'd/dy [0.5*(t - y)^2] = -(t - y), yielding a clean gradient.',
    ),
    Question(
      'With fixed RBF centers, which parameters are updated during training in this simulation?',
      ['Input-to-hidden weights only', 'Hidden-to-output weights and output bias', 'No weights update', 'RBF centers only'],
      1,
      'Fixed Gaussian basis functions turn training into updating the output layer weights.',
    ),
    Question(
      'What is the output of a Gaussian RBF neuron when the input x exactly equals its center c?',
      ['0.0', '0.5', '1.0', 'infinity'],
      2,
      'exp(0) = 1.0, the peak of the Gaussian bell.',
    ),
    Question(
      'As ||x - c|| grows very large, what happens to a Gaussian RBF activation?',
      ['Approaches 0', 'Approaches 1', 'Approaches infinity', 'Oscillates between -1 and 1'],
      0,
      'The negative squared distance causes rapid exponential decay to 0.',
    ),
    Question(
      'How many total trainable scalar weights + biases exist in a 2 -> 3 -> 1 MLP?',
      ['6', '9', '13', '16'],
      2,
      '(2*3 weights + 3 hidden biases) + (3*1 weights + 1 output bias) = 13.',
    ),
    Question(
      'What happens if hidden activation h_j saturates at 1.0 during backpropagation?',
      ['delta_j becomes 0 because h_j*(1 - h_j) = 0', 'delta_j explodes to infinity', 'Output becomes negative', 'Learning rate doubles'],
      0,
      'Saturation zeroes the local derivative, blocking gradient flow to earlier weights.',
    ),
    Question(
      'In the update rule v_j <- v_j + eta * delta_out * h_j, if h_j = 0.0, how much does v_j change?',
      ['Increases by eta', 'Decreases by eta', 'Changes by 0', 'Doubles'],
      2,
      'An inactive hidden unit contributes zero gradient to its outgoing weight.',
    ),
    Question(
      'Which advantage does backpropagation provide over naive finite-difference gradient estimation?',
      ['It computes all weight gradients in a single backward pass instead of one forward pass per weight', 'It removes all hyper-parameters', 'It requires no target labels', 'It guarantees convexity for deep MLPs'],
      0,
      'Reverse-mode autodiff shares intermediate derivatives across the entire graph.',
    ),
  ],
  references: [
    Reference(
      'Learning Representations by Back-Propagating Errors',
      'D. E. Rumelhart, G. E. Hinton, R. J. Williams (1986) — Nature, 323, 533-536',
    ),
    Reference(
      'Multivariable Functional Interpolation and Adaptive Networks',
      'D. S. Broomhead & D. Lowe (1988) — Complex Systems, 2, 321-355',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: SC-4 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
