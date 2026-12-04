import 'package:flutter/material.dart';

import '../../data/models.dart';

/// SC-4 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment sc4Experiment = Experiment(

  id: 19,
  code: 'SC-4',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-4-neural-network-training-and-backpropagation',
  title: 'Neural Network Training and Backpropagation',
  tagline: 'Edit weights, trace gradients, and solve XOR',
  level: 'Intermediate',
  topic: 'Soft Computing',
  minutes: 30,
  icon: Icons.account_tree_rounded,
  gradient: [Color(0xFFE65100), Color(0xFFBF360C)],
  aim: 'Train and inspect a 2 -> H -> 1 MLP on XOR, AND, and OR—editing weights manually, tracing forward/backprop math, and plotting decision boundaries.',
  outcomes: [
    'Trace forward pre-activations z and activations a through a 2-layer MLP',
    'Compute layer deltas and weight gradients via chain-rule backpropagation',
    'Observe how hidden units bend space to separate non-linear XOR',
  ],
  prerequisites: ['MA-3', 'SC-2', 'SC-3'],
  unlocks: ['SC-6', 'DL-1', 'DL-2', 'DL-3', 'DL-4', 'DL-5', 'DL-7', 'AI-5'],
  glossary: [
    GlossaryTerm('Hidden Layer', 'Intermediate neuron layer creating non-linear feature combinations.'),
    GlossaryTerm('Backpropagation', 'Reverse-mode chain rule computing dL/dW for every weight in one backward pass.'),
    GlossaryTerm('Decision Boundary', 'Input-space contour where predicted class probability equals 0.5.'),
    GlossaryTerm('Epoch', 'One complete pass of gradient updates over all training examples.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
