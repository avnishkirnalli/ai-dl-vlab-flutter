import 'package:flutter/material.dart';

import '../../data/models.dart';

/// MA-1 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment ma1Experiment = Experiment(

  id: 1,
  code: 'MA-1',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-1-linear-algebra-visualizer',
  title: 'Linear Algebra Visualizer',
  tagline: 'Transform 2D space with 2x2 matrices',
  level: 'Beginner',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.grid_4x4_rounded,
  gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  aim: 'Visualize 2x2 matrix transformations on 2D basis vectors, area scaling (determinant), invertibility, and non-commutative composition AB vs BA.',
  outcomes: [
    'Interpret columns of a 2x2 matrix as transformed basis vectors e1\' and e2\'',
    'Relate det(A) to signed area scaling, orientation flip, and singularity',
    'Verify empirically why matrix multiplication AB != BA in general',
  ],
  prerequisites: [],
  unlocks: ['MA-4', 'SC-1', 'SC-3', 'SC-5', 'ML-3', 'ML-7', 'DL-3', 'DL-4'],
  glossary: [
    GlossaryTerm('Basis Vector', 'Unit vector along a coordinate axis (e1=(1,0), e2=(0,1)) whose transformed images define the matrix columns.'),
    GlossaryTerm('Determinant', 'ad - bc for a 2x2 matrix; gives signed area scaling factor and equals 0 when space collapses.'),
    GlossaryTerm('Linear Transformation', 'Map T(u+cv)=T(u)+cT(v) preserving origin and straight lines, represented by matrix multiplication.'),
    GlossaryTerm('Singular Matrix', 'Matrix with determinant 0 that flattens 2D space onto a line or point and has no inverse.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
