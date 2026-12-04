import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-7 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml7Experiment = Experiment(

  id: 28,
  code: 'ML-7',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-7-linear-and-regularized-regression',
  title: 'Linear and Regularized Regression',
  tagline: 'Fit OLS, Ridge, and Lasso regression models',
  level: 'Beginner',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.stacked_line_chart_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Fit Ordinary Least Squares, Ridge (L2), and Lasso (L1) regression models to control collinearity and feature sparsity.',
  outcomes: [
    'Solve linear regression via normal equations and gradient descent',
    'Contrast Ridge weight shrinkage with Lasso sparse feature selection',
    'Tune regularization strength alpha via cross-validation',
  ],
  prerequisites: ['MA-1', 'MA-3', 'ST-2'],
  unlocks: ['ML-8', 'ML-11', 'DL-2'],
  glossary: [
    GlossaryTerm('OLS', 'Ordinary Least Squares minimizing sum of squared residuals.'),
    GlossaryTerm('Ridge Regression', 'Linear regression adding an L2 penalty lambda*||w||_2^2 to stabilize weights.'),
    GlossaryTerm('Lasso Regression', 'Linear regression adding an L1 penalty lambda*||w||_1 that drives small weights to zero.'),
    GlossaryTerm('Multicollinearity', 'High correlation among predictors inflating OLS coefficient variance.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
