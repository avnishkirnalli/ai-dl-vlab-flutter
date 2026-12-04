import 'package:flutter/material.dart';

import '../../data/models.dart';

/// MA-4 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment ma4Experiment = Experiment(

  id: 4,
  code: 'MA-4',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-4-eigenvalues-and-eigenvectors',
  title: 'Eigenvalues and Eigenvectors',
  tagline: 'Align v with Av to uncover invariant axes',
  level: 'Intermediate',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.straighten_rounded,
  gradient: [Color(0xFF3949AB), Color(0xFF1A237E)],
  aim: 'Discover real eigenvectors and eigenvalues of 2x2 matrices by rotating a test vector v until it aligns with Av.',
  outcomes: [
    'Identify eigenvector directions where Av is parallel to v',
    'Compute eigenvalues from trace, determinant, and characteristic discriminant',
    'Distinguish symmetric matrices (real orthogonal eigenbases) from pure rotations',
  ],
  prerequisites: ['MA-1'],
  unlocks: ['MA-6', 'ST-9', 'ML-3'],
  glossary: [
    GlossaryTerm('Eigenvector', 'Non-zero vector v whose direction stays unchanged (up to sign) under A: Av = lambda*v.'),
    GlossaryTerm('Eigenvalue', 'Scalar factor lambda by which an eigenvector is stretched or flipped by A.'),
    GlossaryTerm('Characteristic Discriminant', 'tr(A)^2 - 4*det(A); determines whether real eigenvalues are distinct, repeated, or complex.'),
    GlossaryTerm('Symmetric Matrix', 'Matrix equal to its transpose (b = c in 2x2), guaranteed to have real eigenvalues.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
