import 'package:flutter/material.dart';

import '../../data/models.dart';

/// MA-6 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ma6Experiment = Experiment(

  id: 6,
  code: 'MA-6',
  stage: StageId.ma,
  simStatus: SimStatus.comingSoon,
  slug: 'ma-6-singular-value-decomposition-and-matrix-calculus',
  title: 'Singular Value Decomposition and Matrix Calculus',
  tagline: 'Decompose rectangular matrices and Jacobians',
  level: 'Advanced',
  topic: 'Mathematics',
  minutes: 25,
  icon: Icons.view_module_rounded,
  gradient: [Color(0xFF3949AB), Color(0xFF1A237E)],
  aim: 'Understand Singular Value Decomposition (A = U Sigma V^T), low-rank approximation, and vector-valued Jacobians for neural backprop and PCA.',
  outcomes: [
    'Factor any m x n matrix into orthogonal singular vectors and singular values',
    'Approximate matrices with truncated rank-k SVD reconstructions',
    'Compute Jacobian matrices for multi-input, multi-output maps',
  ],
  prerequisites: ['MA-3', 'MA-4'],
  unlocks: ['ML-3', 'DL-7'],
  glossary: [
    GlossaryTerm('Singular Value', 'Non-negative square root of an eigenvalue of A^T A measuring stretching along a principal axis.'),
    GlossaryTerm('Rank-k Approximation', 'Best Frobenius-norm matrix approximation formed by keeping only the top k singular triplets.'),
    GlossaryTerm('Jacobian Matrix', 'Matrix of all first-order partial derivatives of a vector-valued function.'),
    GlossaryTerm('Condition Number', 'Ratio of largest to smallest singular value measuring numerical sensitivity.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
