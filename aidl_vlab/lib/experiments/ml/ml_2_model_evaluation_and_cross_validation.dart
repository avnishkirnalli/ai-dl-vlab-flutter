import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-2 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml2Experiment = Experiment(

  id: 23,
  code: 'ML-2',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-2-model-evaluation-and-cross-validation',
  title: 'Model Evaluation and Cross-Validation',
  tagline: 'K-fold splits, ROC-AUC, and precision-recall',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.assessment_rounded,
  gradient: [Color(0xFF558B2F), Color(0xFF33691E)],
  aim: 'Evaluate classifiers and regressors using K-fold cross-validation, confusion matrices, ROC-AUC, and precision-recall curves without data leakage.',
  outcomes: [
    'Design stratified K-fold validation splits free of preprocessing leakage',
    'Compute precision, recall, F1-score, and ROC-AUC from thresholds',
    'Select evaluation metrics suited to imbalanced datasets',
  ],
  prerequisites: ['ST-3', 'ML-1'],
  unlocks: ['ML-4', 'ML-6', 'ML-8', 'ML-9', 'DL-2'],
  glossary: [
    GlossaryTerm('Cross-Validation', 'Evaluating generalization across K rotating validation folds.'),
    GlossaryTerm('Confusion Matrix', 'Table of TP, FP, TN, and FN counts.'),
    GlossaryTerm('ROC-AUC', 'Area under the True Positive vs False Positive rate curve across all thresholds.'),
    GlossaryTerm('Data Leakage', 'Invalid use of validation/test statistics during training or scaling.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
