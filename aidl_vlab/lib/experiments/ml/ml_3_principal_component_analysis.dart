import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-3 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml3Experiment = Experiment(

  id: 24,
  code: 'ML-3',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-3-principal-component-analysis',
  title: 'Principal Component Analysis',
  tagline: 'Project high-dimensional variance onto PCs',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.compress_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Reduce dimensionality with Principal Component Analysis by projecting centered data onto top covariance eigenvectors.',
  outcomes: [
    'Standardize features and compute principal directions from covariance/SVD',
    'Interpret explained-variance scree plots to choose component count k',
    'Measure reconstruction error after low-dimensional projection',
  ],
  prerequisites: ['MA-1', 'MA-4', 'MA-6', 'ST-2'],
  unlocks: ['ML-5', 'ML-10'],
  glossary: [
    GlossaryTerm('Principal Component', 'Orthogonal unit direction maximizing projected data variance.'),
    GlossaryTerm('Explained Variance Ratio', 'Fraction of total dataset variance captured by a principal component.'),
    GlossaryTerm('Scree Plot', 'Line chart of eigenvalues vs component index used to pick dimensionality k.'),
    GlossaryTerm('Orthogonal Projection', 'Linear mapping onto a lower-dimensional subspace minimizing squared residual distance.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
