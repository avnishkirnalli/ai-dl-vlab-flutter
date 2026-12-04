import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-8 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml8Experiment = Experiment(

  id: 29,
  code: 'ML-8',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-8-logistic-regression-and-k-nearest-neighbors',
  title: 'Logistic Regression and K-Nearest Neighbors',
  tagline: 'Compare parametric logits with lazy distance voting',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.bubble_chart_rounded,
  gradient: [Color(0xFF558B2F), Color(0xFF33691E)],
  aim: 'Contrast probabilistic linear Logistic Regression against non-parametric K-Nearest Neighbors classification boundaries.',
  outcomes: [
    'Interpret log-odds, sigmoid probabilities, and binary cross-entropy',
    'Examine how K and feature scaling govern KNN boundaries',
    'Compare parametric inference speed against lazy distance lookup',
  ],
  prerequisites: ['ST-1', 'ML-2', 'ML-7'],
  unlocks: ['ML-9'],
  glossary: [
    GlossaryTerm('Log-Odds (Logit)', 'log(p/(1-p)) modeled as a linear function w^T x + b in logistic regression.'),
    GlossaryTerm('Binary Cross-Entropy', 'Convex classification loss -y*log(p) - (1-y)*log(1-p).'),
    GlossaryTerm('Lazy Learner', 'Algorithm like KNN that defers computation from training to query time.'),
    GlossaryTerm('Feature Scaling', 'Standardizing feature ranges so large-scale variables do not dominate distances.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
