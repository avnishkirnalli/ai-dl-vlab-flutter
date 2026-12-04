import 'package:flutter/material.dart';

import '../../data/models.dart';

/// SC-1 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment sc1Experiment = Experiment(

  id: 16,
  code: 'SC-1',
  stage: StageId.sc,
  simStatus: SimStatus.comingSoon,
  slug: 'sc-1-mcculloch-pitts-neuron-and-perceptron-learning',
  title: 'McCulloch-Pitts Neuron and Perceptron Learning',
  tagline: 'Threshold logic gates and linear separability',
  level: 'Beginner',
  topic: 'Soft Computing',
  minutes: 20,
  icon: Icons.memory_rounded,
  gradient: [Color(0xFFF4511E), Color(0xFFBF360C)],
  aim: 'Build McCulloch-Pitts threshold logic gates and train single-layer Perceptrons, observing linear separability and the XOR limit.',
  outcomes: [
    'Implement AND, OR, and NOT using McCulloch-Pitts weights and thresholds',
    'Apply the Perceptron update rule to linearly separable points',
    'Explain geometrically why a single perceptron cannot solve XOR',
  ],
  prerequisites: ['MA-1'],
  unlocks: ['SC-2'],
  glossary: [
    GlossaryTerm('McCulloch-Pitts Neuron', 'Binary threshold unit firing 1 when weighted inputs reach threshold theta.'),
    GlossaryTerm('Perceptron Rule', 'Error-driven update w <- w + eta*(y - y_hat)*x converging on separable data.'),
    GlossaryTerm('Linear Separability', 'Property where two classes can be divided by a single hyperplane.'),
    GlossaryTerm('Bias Threshold', 'Additive offset shifting the separating hyperplane away from the origin.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
