import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-9 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment st9Experiment = Experiment(

  id: 15,
  code: 'ST-9',
  stage: StageId.st,
  simStatus: SimStatus.comingSoon,
  slug: 'st-9-multivariate-covariance-and-maximum-likelihood-estimation',
  title: 'Multivariate Covariance and Maximum Likelihood Estimation',
  tagline: 'Model correlated features and fit MLE parameters',
  level: 'Advanced',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.scatter_plot_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Model joint multivariate Gaussian distributions via covariance matrices and estimate parameters using Maximum Likelihood Estimation (MLE).',
  outcomes: [
    'Compute covariance, correlation matrices, and Mahalanobis distance',
    'Derive and maximize log-likelihood functions for parametric families',
    'Use Fisher information and AIC/BIC for likelihood-based model selection',
  ],
  prerequisites: ['MA-4', 'ST-1', 'ST-5'],
  unlocks: ['ML-5', 'ML-10'],
  glossary: [
    GlossaryTerm('Covariance Matrix', 'Symmetric positive semi-definite matrix storing pairwise feature variances and covariances.'),
    GlossaryTerm('Maximum Likelihood (MLE)', 'Parameter estimator maximizing the log-probability of observed data.'),
    GlossaryTerm('Mahalanobis Distance', 'Scale- and correlation-aware distance measured in standard deviations from the mean.'),
    GlossaryTerm('AIC / BIC', 'Information criteria balancing log-likelihood goodness-of-fit against parameter count.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
