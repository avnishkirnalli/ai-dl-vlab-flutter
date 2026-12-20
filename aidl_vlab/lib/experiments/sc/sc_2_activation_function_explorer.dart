import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'sc_2_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Sc2Simulation();

/// SC-2 — Independent experiment unit.
const Experiment sc2Experiment = Experiment(
  id: 17,
  code: 'SC-2',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-2-activation-function-explorer',
  title: 'Activation Function Explorer',
  tagline: 'Compare non-linearities, derivatives, and Softmax',
  level: 'Beginner',
  topic: 'Soft Computing',
  minutes: 15,
  icon: Icons.ssid_chart_rounded,
  gradient: [Color(0xFFE65100), Color(0xFFBF360C)],
  aim: 'Explore neural activation functions (Step, Sigmoid, Tanh, ReLU, Leaky ReLU, and Softmax), inspecting their curves, derivatives, saturation regimes, and probability outputs.',
  outcomes: [
    'Compare saturating (Sigmoid/Tanh) vs non-saturating (ReLU/Leaky ReLU) activations',
    'Identify vanishing gradients and dead-ReLU behavior from derivative plots',
    'Explain how Softmax converts a logit vector into normalized probabilities',
  ],
  prerequisites: ['MA-3', 'SC-1'],
  unlocks: ['SC-3', 'SC-4'],
  glossary: [
    GlossaryTerm('Activation Function', 'Non-linear map applied to neuron pre-activation z enabling universal approximation.'),
    GlossaryTerm('ReLU', 'Rectified Linear Unit max(0, z) avoiding positive-side gradient saturation.'),
    GlossaryTerm('Vanishing Gradient', 'Shrinking backprop signal caused by small activation derivatives like sigmoid <= 0.25.'),
    GlossaryTerm('Softmax', 'Normalized exponential map exp(z_i)/sum(exp(z_j)) producing class probabilities.'),
  ],
  theory: [
    TheorySection(
      'Why Non-Linear Activations Are Essential',
      'Without a non-linear activation function, stacking multiple linear layers collapses into a single linear transformation. Non-linearities allow neural networks to bend decision boundaries and approximate complex functions.',
    ),
    TheorySection(
      'Saturating Curves: Step, Sigmoid, and Tanh',
      'Step outputs binary {0, 1} with zero gradient everywhere except the jump at 0. Sigmoid maps real inputs smoothly into (0, 1), but its derivative peaks at only 0.25 and vanishes for large |x|. Tanh is zero-centered in (-1, 1) with peak derivative 1.0 at x = 0, which often improves optimization over Sigmoid.',
      equation: 'sigma(x) = 1 / (1 + e^-x),   sigma\'(x) = sigma(x)(1 - sigma(x))\ntanh\'(x) = 1 - tanh(x)^2',
      equationCaption: 'Small derivatives in deep chains shrink backpropagated gradients exponentially.',
    ),
    TheorySection(
      'Rectified Activations: ReLU & Leaky ReLU',
      'ReLU(x) = max(0, x) keeps a constant gradient of 1 for all positive inputs, accelerating deep network training. However, neurons stuck at x < 0 receive zero gradient ("dying ReLU"). Leaky ReLU assigns a small positive slope (0.01) for x < 0 so gradients continue flowing.',
      equation: 'ReLU(x) = max(0, x)    |    Leaky ReLU(x) = max(0.01x, x)',
      equationCaption: 'Leaky ReLU preserves a small 0.01 gradient in the negative half-line.',
    ),
    TheorySection(
      'Multi-Class Output: Softmax',
      'Softmax generalizes Sigmoid to a vector of raw class scores (logits), exponentiating and normalizing them so outputs are strictly positive and sum to 1. Subtracting max(z) before exponentiating prevents numerical overflow without changing probabilities.',
      equation: 'softmax(z_i) = exp(z_i - max(z)) / sum_j exp(z_j - max(z))',
      equationCaption: 'Shift invariance ensures safe floating-point evaluation.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select Sigmoid and toggle Show f(x) to Showing f\'(x).',
      'Slide x across [-5, 5] and verify the derivative peaks at 0.25 when x = 0 and vanishes near ±5.',
    ),
    ProcedureStep(
      'Compare Tanh against Sigmoid with Compare Mode turned On.',
      'Observe Tanh is zero-centered in (-1, 1) with derivative peaking at 1.0 (four times Sigmoid\'s peak).',
    ),
    ProcedureStep(
      'Select ReLU and switch between f(x) and f\'(x) across negative and positive x.',
      'Note the exact derivative drop to 0 for x < 0 and jump to 1 for x > 0.',
    ),
    ProcedureStep(
      'Select Leaky ReLU and check f\'(-3.0).',
      'Verify the derivative stays at 0.01 instead of 0, preventing dead neurons.',
    ),
    ProcedureStep(
      'Select Softmax and adjust the three logit sliders (Class A, B, C).',
      'Observe the probability bars dynamically renormalize so their sum is always 100%.',
    ),
  ],
  preTest: [
    Question(
      'What happens if a deep neural network uses only linear activations in every layer?',
      ['It learns XOR twice as fast', 'All layers collapse into a single linear transformation', 'Gradients become infinite', 'Outputs become probabilities'],
      1,
      'A composition of linear functions is always linear.',
    ),
    Question(
      'What is the output range of the Sigmoid function?',
      ['(-1, 1)', '(0, 1)', '[0, infinity)', '{0, 1}'],
      1,
      'Sigmoid smoothly maps (-infinity, +infinity) into (0, 1).',
    ),
    Question(
      'What is the output value of ReLU(-3.5)?',
      ['-3.5', '-0.035', '0.0', '3.5'],
      2,
      'ReLU(x) = max(0, x) = 0 for negative inputs.',
    ),
    Question(
      'Which activation function converts a vector of logits into a probability distribution summing to 1?',
      ['Step', 'ReLU', 'Leaky ReLU', 'Softmax'],
      3,
      'Softmax normalizes exponentiated logits so they are positive and sum to 1.',
    ),
    Question(
      'Why is Step activation unsuitable for standard gradient-based backpropagation?',
      ['It is always negative', 'Its derivative is 0 everywhere except the jump at 0', 'It cannot represent 0 or 1', 'It is too slow to compute'],
      1,
      'Zero derivatives give backpropagation no useful update direction.',
    ),
  ],
  postTest: [
    Question(
      'What is the maximum value of the Sigmoid derivative f\'(x)?',
      ['0.25 (at x = 0)', '0.50 (at x = 0)', '1.00 (at x = 0)', '2.00 (at x = 1)'],
      0,
      'At x = 0, sigma(0) = 0.5, so sigma\'(0) = 0.5 * 0.5 = 0.25.',
    ),
    Question(
      'What is the maximum value of the Tanh derivative f\'(x)?',
      ['0.25', '0.50', '1.00', '2.00'],
      2,
      'At x = 0, tanh(0) = 0, so tanh\'(0) = 1 - 0^2 = 1.0.',
    ),
    Question(
      'Which problem occurs when a ReLU neuron receives negative pre-activations for every sample?',
      ['Exploding variance', 'Dying ReLU (permanently zero output and zero gradient)', 'Over-normalization', 'Softmax overflow'],
      1,
      'With zero gradient for x < 0, weights stop updating for that neuron.',
    ),
    Question(
      'How does Leaky ReLU address the dying ReLU problem?',
      ['It caps outputs at 1.0', 'It keeps a small positive slope (0.01) for x < 0', 'It shifts outputs to (0, 1)', 'It uses a binary threshold'],
      1,
      'A 0.01 negative slope ensures non-zero gradient flow when x < 0.',
    ),
    Question(
      'For x = -4.0, what is Leaky ReLU(x) with alpha = 0.01?',
      ['0.0', '-0.04', '-0.4', '-4.0'],
      1,
      '0.01 * (-4.0) = -0.04.',
    ),
    Question(
      'Why do we subtract max(z) from every logit before computing exp(z) in Softmax?',
      ['To change the predicted class', 'To prevent floating-point overflow while leaving probabilities unchanged', 'To make outputs negative', 'To zero out the smallest logit'],
      1,
      'Adding a constant shift cancels out between numerator and denominator in Softmax.',
    ),
    Question(
      'If all three Softmax logits are equal ([2, 2, 2]), what are the output probabilities?',
      ['[0.5, 0.5, 0.0]', '[1/3, 1/3, 1/3]', '[1.0, 0.0, 0.0]', '[0.2, 0.2, 0.2]'],
      1,
      'Equal logits receive equal probability mass summing to 1.',
    ),
    Question(
      'Why can Tanh often converge faster than Sigmoid in hidden layers?',
      ['It is bounded above by 100', 'It is zero-centered and has a 4x larger peak derivative', 'It has zero derivative at 0', 'It is linear everywhere'],
      1,
      'Zero-centered outputs and steeper slope near 0 reduce zigzagging in gradient updates.',
    ),
    Question(
      'What is the derivative of ReLU(x) for x = 4.2?',
      ['0.0', '0.01', '1.0', '4.2'],
      2,
      'For all x > 0, ReLU(x) = x, so ReLU\'(x) = 1.0.',
    ),
    Question(
      'What causes the vanishing gradient problem in deep Sigmoid networks?',
      ['Multiplying many derivatives each <= 0.25 shrinks the gradient exponentially toward 0', 'Sigmoid outputs negative values', 'Sigmoid is discontinuous', 'Learning rate is always 1'],
      0,
      'Chain-rule products of numbers <= 0.25 vanish rapidly across multiple layers.',
    ),
  ],
  references: [
    Reference(
      'Deep Learning',
      'Ian Goodfellow, Yoshua Bengio, Aaron Courville (2016) — MIT Press',
    ),
    Reference(
      'Rectifier Nonlinearities Improve Neural Network Acoustic Models',
      'A. L. Maas, A. Y. Hannun, A. Y. Ng (2013) — ICML',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: SC-2 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
