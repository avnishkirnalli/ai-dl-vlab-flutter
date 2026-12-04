import 'package:flutter/material.dart';

import '../../data/models.dart';

/// SC-2 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment sc2Experiment = Experiment(

  id: 17,
  code: 'SC-2',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-2-activation-function-explorer',
  title: 'Activation Function Explorer',
  tagline: 'Compare 17 non-linearities and Softmax outputs',
  level: 'Beginner',
  topic: 'Soft Computing',
  minutes: 15,
  icon: Icons.ssid_chart_rounded,
  gradient: [Color(0xFFE65100), Color(0xFFBF360C)],
  aim: 'Explore 17 neural activation functions (Step through Softmax), inspecting their formulas, derivatives, saturation regimes, and probability outputs.',
  outcomes: [
    'Compare saturating (Sigmoid/Tanh) vs non-saturating (ReLU/GELU/Swish) activations',
    'Identify dead-ReLU vs leaky/smooth alternatives (Leaky ReLU, ELU, Mish)',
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
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
