import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-11 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml11Experiment = Experiment(

  id: 32,
  code: 'ML-11',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-11-gradient-boosting-and-feature-engineering',
  title: 'Gradient Boosting and Feature Engineering',
  tagline: 'Sequential residual trees and feature pipelines',
  level: 'Advanced',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.auto_graph_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Build sequential Gradient Boosted Trees fitting pseudo-residuals alongside leak-free feature encoding and scaling pipelines.',
  outcomes: [
    'Contrast sequential bias-reducing boosting against parallel bagging',
    'Trace how shrinkage (learning rate) and tree depth regularize boosting',
    'Assemble ColumnTransformer-style encoding and scaling pipelines',
  ],
  prerequisites: ['ML-4', 'ML-6', 'ML-7'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Gradient Boosting', 'Stage-wise additive ensemble fitting each new tree to the negative loss gradient.'),
    GlossaryTerm('Shrinkage', 'Learning rate scaling each tree\'s contribution to prevent overfitting.'),
    GlossaryTerm('One-Hot Encoding', 'Converting categorical levels into orthogonal binary indicator columns.'),
    GlossaryTerm('Feature Pipeline', 'Ordered preprocessing + estimator workflow fitted strictly on training folds.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
