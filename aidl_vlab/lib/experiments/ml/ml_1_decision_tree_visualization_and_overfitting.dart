import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-1 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml1Experiment = Experiment(

  id: 22,
  code: 'ML-1',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-1-decision-tree-visualization-and-overfitting',
  title: 'Decision Tree Visualization and Overfitting',
  tagline: 'Split impurity and prune over-deep trees',
  level: 'Beginner',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.park_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Visualize recursive Gini/Entropy splits in Decision Trees and see how unpruned depth overfits noise.',
  outcomes: [
    'Compute Gini impurity and Information Gain for candidate splits',
    'Recognize axis-aligned rectangular decision regions',
    'Prevent overfitting using max-depth limits and cost-complexity pruning',
  ],
  prerequisites: ['ST-2'],
  unlocks: ['ML-2', 'ML-6'],
  glossary: [
    GlossaryTerm('Gini Impurity', '1 - sum(p_k^2); equals 0 for a pure leaf node.'),
    GlossaryTerm('Information Gain', 'Entropy reduction achieved by partitioning data on a feature threshold.'),
    GlossaryTerm('Cost-Complexity Pruning', 'Removing weak branches penalized by alpha * |leaves| to improve generalization.'),
    GlossaryTerm('Leaf Node', 'Terminal decision-tree node outputting a class vote or mean value.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
