import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_1_activation_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment experiment) =>
    const Dl1ActivationSimulation();

const Experiment dl1Experiment = Experiment(
  id: 48,
  code: 'DL-1',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-1-activation-function-explorer',
  title: 'Activation Function Explorer',
  tagline: 'Compare activation outputs and their gradients',
  level: 'Beginner',
  topic: 'Deep Learning',
  minutes: 15,
  icon: Icons.show_chart_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Explore how activation functions transform neuron inputs and change gradients flowing through a network.',
  outcomes: [
    'Compare sigmoid, tanh, ReLU, Leaky ReLU, and softmax outputs',
    'Relate activation derivatives to vanishing or preserved gradients',
    'Explain why nonlinear activations let stacked layers model nonlinear functions',
  ],
  prerequisites: ['MA-3'],
  unlocks: ['DL-2'],
  theory: [
    TheorySection(
      'A neuron and its activation',
      'A neuron first computes a weighted sum, then applies a nonlinear function. Without a nonlinearity, stacking linear layers is still equivalent to one linear transformation.',
      equation: 'z = wᵀx + b,   a = f(z)',
      equationCaption: 'Weighted input followed by activation',
    ),
    TheorySection(
      'Common activation functions',
      'Sigmoid maps to probabilities, tanh is zero-centred, ReLU keeps positive values, and Leaky ReLU preserves a small negative slope.',
      equation: 'σ(z)=1/(1+e⁻ᶻ),   tanh′(z)=1−tanh²(z),   ReLU(z)=max(0,z)',
      equationCaption: 'Outputs and derivatives used in the explorer',
    ),
    TheorySection(
      'Softmax probabilities',
      'Softmax transforms a vector of logits into probabilities that sum to one. The demo shows the first probability for the two-logit vector [z, 0].',
      equation: 'softmax(z)ᵢ = eᶻⁱ / Σⱼ eᶻʲ',
      equationCaption: 'Stable implementations subtract the maximum logit',
    ),
    TheorySection(
      'Gradient flow through depth',
      'During backpropagation, local derivatives multiply along a path. Repeated small derivatives can make early layers learn very slowly.',
      equation: '∂L/∂z₀ = (∂L/∂zₙ) Πₖ₌₁ⁿ f′(zₖ)',
      equationCaption: 'The gradient is a product across layers',
    ),
  ],
  glossary: [
    GlossaryTerm(
      'Activation',
      'A function applied to a neuron’s weighted input.',
    ),
    GlossaryTerm(
      'Nonlinearity',
      'A transformation that lets a network represent nonlinear relationships.',
    ),
    GlossaryTerm(
      'Saturation',
      'A region where a function changes very little and its derivative is small.',
    ),
    GlossaryTerm(
      'Softmax',
      'A function mapping logits to a probability distribution.',
    ),
  ],
  preTest: [
    Question(
      'What does an activation function receive?',
      [
        'A neuron weighted input',
        'A class label only',
        'A batch size',
        'A learning-rate schedule',
      ],
      0,
      'The activation is applied to z = wᵀx + b.',
    ),
    Question(
      'What happens when only linear layers are stacked?',
      [
        'They remain equivalent to a linear map',
        'They always learn XOR',
        'They output probabilities',
        'They remove all gradients',
      ],
      0,
      'Compositions of linear maps are still linear.',
    ),
    Question(
      'What is the sigmoid output range?',
      ['(0, 1)', '(-∞, ∞)', '(-1, 1)', '[0, ∞)'],
      0,
      'Sigmoid maps finite inputs into values between zero and one.',
    ),
    Question(
      'Which activation keeps a small negative slope?',
      ['Leaky ReLU', 'Step', 'Softmax', 'Linear'],
      0,
      'Leaky ReLU uses a small slope for negative inputs.',
    ),
    Question(
      'What does softmax produce?',
      [
        'Probabilities summing to one',
        'A binary tree',
        'A scalar loss only',
        'A gradient vector only',
      ],
      0,
      'Softmax normalizes a vector of logits into probabilities.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose an activation',
      'Select one function from the activation chips.',
    ),
    ProcedureStep(
      'Set the input',
      'Move the input slider across negative and positive values.',
    ),
    ProcedureStep(
      'Compare output and slope',
      'Observe the function graph, output, and derivative at the selected input.',
    ),
    ProcedureStep(
      'Vary network depth',
      'Change the layer count and see the repeated derivative product.',
    ),
    ProcedureStep(
      'Compare functions',
      'Repeat the same input for different activations and explain the gradient differences.',
    ),
  ],
  postTest: [
    Question(
      'At a large positive input, sigmoid is usually:',
      [
        'Near 1 and saturated',
        'Near -1',
        'Unbounded',
        'Exactly equal to the input',
      ],
      0,
      'Sigmoid approaches one and its derivative approaches zero.',
    ),
    Question(
      'The derivative of tanh can be written as:',
      ['1 − tanh²(z)', 'z² + 1', 'max(0,z)', 'eᶻ'],
      0,
      'The tanh derivative is one minus the squared output.',
    ),
    Question(
      'For ReLU at a negative input, the output is:',
      ['0', 'The input', '1', 'Undefined'],
      0,
      'ReLU clips negative inputs to zero.',
    ),
    Question(
      'For Leaky ReLU at a negative input, the output is:',
      ['A small negative value', 'Always one', 'Always zero', 'A probability'],
      0,
      'Its negative branch has a small nonzero slope.',
    ),
    Question(
      'Why is nonlinearity important in a deep network?',
      [
        'It permits nonlinear decision functions',
        'It guarantees zero loss',
        'It removes the need for data',
        'It makes every layer invertible',
      ],
      0,
      'Without nonlinear activations, stacked layers collapse to a linear transformation.',
    ),
    Question(
      'If each of five layers contributes a derivative of 0.25, the product is:',
      ['0.25⁵', '5 × 0.25', '1.25', '0.25 + 5'],
      0,
      'Chain-rule derivatives multiply across layers.',
    ),
    Question(
      'The derivative of ReLU for positive input is:',
      ['1', '0', 'The input value', 'Undefined'],
      0,
      'The positive branch is the identity function.',
    ),
    Question(
      'Softmax is applied to:',
      [
        'A vector of logits',
        'A single class name',
        'A model checkpoint',
        'A convolution kernel only',
      ],
      0,
      'Softmax normalizes a vector of class scores.',
    ),
    Question(
      'For logits [z, 0], the first softmax probability equals:',
      ['sigmoid(z)', 'tanh(z)', 'ReLU(z)', 'z²'],
      0,
      'eᶻ/(eᶻ+1) is sigmoid(z).',
    ),
    Question(
      'A near-zero derivative across many layers can cause:',
      [
        'Vanishing gradients',
        'More hidden units',
        'Guaranteed overfitting',
        'A larger input image',
      ],
      0,
      'Multiplying small derivatives makes upstream gradients shrink.',
    ),
  ],
  references: [
    Reference('Deep Learning', 'Goodfellow, Bengio, and Courville, Chapter 6.'),
    Reference('Gaussian Error Linear Units', 'Hendrycks and Gimpel, 2016.'),
    Reference(
      'Activation Functions: Comparison of Trends in Practice and Research',
      'Dubey, Singh, and Chaudhuri, Neurocomputing, 2022.',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
