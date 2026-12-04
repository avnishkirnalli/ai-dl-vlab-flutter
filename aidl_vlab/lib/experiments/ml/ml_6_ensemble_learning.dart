import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-6 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml6Experiment = Experiment(

  id: 27,
  code: 'ML-6',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-6-ensemble-learning',
  title: 'Ensemble Learning',
  tagline: 'Bagging, Random Forests, and variance reduction',
  level: 'Advanced',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.forest_rounded,
  gradient: [Color(0xFF558B2F), Color(0xFF33691E)],
  aim: 'Combine diverse base learners via Bagging, Random Forests, and Stacking to cut variance and outperform single models.',
  outcomes: [
    'Explain how bootstrap aggregation and random feature subsets de-correlate trees',
    'Use Out-of-Bag (OOB) samples for internal validation',
    'Contrast parallel variance-reducing bagging with meta-learner stacking',
  ],
  prerequisites: ['ML-1', 'ML-2', 'ML-4'],
  unlocks: ['ML-11'],
  glossary: [
    GlossaryTerm('Bagging', 'Bootstrap Aggregating: training base models on resampled datasets and averaging predictions.'),
    GlossaryTerm('Out-of-Bag (OOB)', '~36.8% of training samples omitted from a bootstrap draw, usable for validation.'),
    GlossaryTerm('Feature Subsampling', 'Restricting each tree split to a random subset of features to reduce correlation.'),
    GlossaryTerm('Stacking', 'Training a meta-model over out-of-fold predictions from diverse base estimators.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
