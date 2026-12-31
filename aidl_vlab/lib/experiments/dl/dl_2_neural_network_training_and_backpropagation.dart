import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_2_backpropagation_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment experiment) =>
    const Dl2BackpropagationSimulation();

const Experiment dl2Experiment = Experiment(
  id: 49,
  code: 'DL-2',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-2-neural-network-training-and-backpropagation',
  title: 'Neural Network Training and Backpropagation',
  tagline: 'Trace forward passes and gradient updates',
  level: 'Intermediate',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.account_tree_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Train a small neural network on Boolean datasets and inspect how backpropagation updates its weights.',
  outcomes: [
    'Trace hidden and output activations in a forward pass',
    'Calculate output and hidden-layer error signals',
    'Observe loss and predictions change after gradient updates',
  ],
  prerequisites: ['DL-1', 'MA-3', 'ML-2'],
  unlocks: ['DL-3', 'DL-4', 'DL-5', 'DL-6', 'DL-7', 'DL-9'],
  theory: [
    TheorySection(
      'Forward propagation',
      'Each layer computes a weighted sum plus bias, then applies an activation. The network output is the prediction used to calculate a loss.',
      equation: 'zˡ = Wˡaˡ⁻¹ + bˡ,   aˡ = σ(zˡ)',
      equationCaption: 'Layer-by-layer forward pass',
    ),
    TheorySection(
      'Loss and gradient descent',
      'The demo uses half squared error averaged over the selected Boolean dataset. Gradient descent changes parameters in the direction that reduces the loss.',
      equation: 'L = (1/2m) Σᵢ (ŷᵢ−yᵢ)²,   θ ← θ − η∇L',
      equationCaption: 'η is the learning rate',
    ),
    TheorySection(
      'Backpropagation',
      'The output error is propagated backward through the output weights and each hidden activation derivative. These deltas give gradients for weights and biases.',
      equation: 'δᴸ=(aᴸ−y)⊙σ′(zᴸ),   δˡ=((Wˡ⁺¹)ᵀδˡ⁺¹)⊙σ′(zˡ)',
      equationCaption: 'Chain rule for output and hidden layers',
    ),
    TheorySection(
      'Parameter updates',
      'The gradient for a weight connects a layer error signal with the activation that entered that layer. A learning rate controls the update size.',
      equation: '∂L/∂Wˡ = δˡ(aˡ⁻¹)ᵀ,   Wˡ ← Wˡ − η∂L/∂Wˡ',
      equationCaption: 'Weight-gradient and update rule',
    ),
  ],
  glossary: [
    GlossaryTerm(
      'Forward pass',
      'Computing activations from input toward the output.',
    ),
    GlossaryTerm(
      'Backpropagation',
      'Applying the chain rule to calculate parameter gradients.',
    ),
    GlossaryTerm(
      'Learning rate',
      'A scale controlling the size of each gradient update.',
    ),
    GlossaryTerm(
      'Epoch',
      'One pass through all examples in a training dataset.',
    ),
  ],
  preTest: [
    Question(
      'What is computed during the forward pass?',
      [
        'Layer activations and prediction',
        'Only the gradients',
        'Only the test labels',
        'A random weight reset',
      ],
      0,
      'The forward pass transforms inputs through the network to produce a prediction.',
    ),
    Question(
      'What is the role of a loss function?',
      [
        'Measure prediction error',
        'Choose image dimensions',
        'Set the number of classes',
        'Normalize the source code',
      ],
      0,
      'The loss quantifies disagreement between predictions and targets.',
    ),
    Question(
      'Which rule is used to propagate gradients backward?',
      ['Chain rule', 'Bayes rule only', 'Pythagorean theorem', 'Sorting'],
      0,
      'Backpropagation applies the chain rule through composed operations.',
    ),
    Question(
      'A learning rate controls:',
      [
        'The scale of parameter updates',
        'The number of input features',
        'The target labels',
        'The activation type only',
      ],
      0,
      'The learning rate multiplies the gradient update.',
    ),
    Question(
      'An epoch is:',
      [
        'One pass over the training examples',
        'One model layer',
        'One class probability',
        'A gradient component',
      ],
      0,
      'An epoch processes the full training dataset once.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select a dataset',
      'Choose XOR, AND, or OR to define the input-target examples.',
    ),
    ProcedureStep(
      'Configure the network',
      'Choose an activation and hidden-layer width.',
    ),
    ProcedureStep(
      'Inspect a sample',
      'Select an input pair and examine its output and gradient signals.',
    ),
    ProcedureStep(
      'Train an epoch',
      'Advance training and observe the loss curve and predictions.',
    ),
    ProcedureStep(
      'Compare settings',
      'Reset and repeat with a different activation or learning rate.',
    ),
  ],
  postTest: [
    Question(
      'For a sigmoid output with squared error, the output delta includes:',
      ['(ŷ−y)σ′(z)', 'ŷ+y', 'z²', 'The number of epochs'],
      0,
      'The output error is multiplied by the local sigmoid derivative.',
    ),
    Question(
      'The hidden error depends on:',
      [
        'The next-layer weights and next-layer delta',
        'Only the hidden bias',
        'The dataset name',
        'The epoch counter',
      ],
      0,
      'Backpropagated error is weighted by downstream connections.',
    ),
    Question(
      'The gradient of a weight is based on:',
      [
        'Its source activation and destination delta',
        'The learning rate only',
        'The sample index only',
        'The loss history length',
      ],
      0,
      'For a dense layer, the gradient is an outer product of delta and input activation.',
    ),
    Question(
      'If the learning rate is too large, updates may:',
      [
        'Overshoot and destabilize training',
        'Always reach the minimum in one step',
        'Have no effect',
        'Change the dataset labels',
      ],
      0,
      'Large steps can pass the low-loss region and diverge.',
    ),
    Question(
      'Which dataset is not linearly separable?',
      ['XOR', 'AND', 'OR', 'A single point'],
      0,
      'XOR requires a nonlinear decision boundary.',
    ),
    Question(
      'Why use nonlinear hidden activations?',
      [
        'To model nonlinear decision boundaries',
        'To remove the output layer',
        'To guarantee generalization',
        'To avoid all gradients',
      ],
      0,
      'Nonlinear activations allow a network to represent nonlinear functions.',
    ),
    Question(
      'What does a falling training loss usually indicate?',
      [
        'The model is fitting the training examples better',
        'The network has no parameters',
        'Accuracy must be zero',
        'The input has changed shape',
      ],
      0,
      'A lower loss means the current predictions better match their targets under that loss.',
    ),
    Question(
      'For binary prediction with a 0.5 threshold, output 0.8 maps to:',
      ['Class 1', 'Class 0', 'Both classes equally', 'No prediction'],
      0,
      'Values at or above 0.5 are assigned class 1.',
    ),
    Question(
      'What does resetting the simulation do?',
      [
        'Restore the initial deterministic weights',
        'Delete the dataset',
        'Change the output activation to ReLU',
        'Increase the epoch count',
      ],
      0,
      'Reset restores the defined initial network and clears training history.',
    ),
    Question(
      'Backpropagation computes:',
      [
        'Gradients for parameters',
        'New training labels',
        'A larger input dataset',
        'A random class order only',
      ],
      0,
      'The algorithm calculates derivatives used by the optimizer.',
    ),
  ],
  references: [
    Reference(
      'Deep Learning',
      'Goodfellow, Bengio, and Courville, Chapters 6 and 8.',
    ),
    Reference(
      'Neural Networks and Deep Learning',
      'Michael Nielsen, Chapters 1–3.',
    ),
    Reference(
      'The Elements of Statistical Learning',
      'Hastie, Tibshirani, and Friedman, sections on neural networks.',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
