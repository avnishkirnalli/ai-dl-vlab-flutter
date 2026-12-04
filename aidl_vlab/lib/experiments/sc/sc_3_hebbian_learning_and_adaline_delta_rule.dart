import 'package:flutter/material.dart';

import '../../data/models.dart';

/// SC-3 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment sc3Experiment = Experiment(

  id: 18,
  code: 'SC-3',
  stage: StageId.sc,
  simStatus: SimStatus.comingSoon,
  slug: 'sc-3-hebbian-learning-and-adaline-delta-rule',
  title: 'Hebbian Learning and ADALINE Delta Rule',
  tagline: 'Associative weights and LMS error minimization',
  level: 'Intermediate',
  topic: 'Soft Computing',
  minutes: 20,
  icon: Icons.device_hub_rounded,
  gradient: [Color(0xFFF4511E), Color(0xFFBF360C)],
  aim: 'Compare unsupervised Hebbian correlation learning with supervised ADALINE Least Mean Squares (Widrow-Hoff delta rule).',
  outcomes: [
    'Apply Hebb\'s rule to strengthen co-activated input-output weights',
    'Contrast Perceptron hard-threshold updates with ADALINE continuous linear error',
    'Derive the Widrow-Hoff LMS gradient step on squared error',
  ],
  prerequisites: ['MA-1', 'SC-2'],
  unlocks: ['SC-4', 'SC-5'],
  glossary: [
    GlossaryTerm('Hebbian Learning', 'Correlation rule dW proportional to x * y strengthening co-firing connections.'),
    GlossaryTerm('ADALINE', 'Adaptive Linear Neuron minimizing MSE on linear pre-activations prior to thresholding.'),
    GlossaryTerm('Delta Rule (LMS)', 'Gradient step w <- w + eta*(target - z)*x on linear output z.'),
    GlossaryTerm('Weight Decay', 'Regularization preventing unbounded weight growth under pure Hebbian updates.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
