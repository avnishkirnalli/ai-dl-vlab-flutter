import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-9 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml9Experiment = Experiment(

  id: 30,
  code: 'ML-9',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-9-support-vector-machines-and-kernel-methods',
  title: 'Support Vector Machines and Kernel Methods',
  tagline: 'Maximize margins with hinge loss and RBF kernels',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.align_horizontal_center_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Find maximum-margin hyperplanes with soft-margin Support Vector Machines and map non-linear data using RBF and polynomial kernels.',
  outcomes: [
    'Identify support vectors lying on or inside the 2/||w|| margin',
    'Control margin width vs violation tolerance via C and hinge loss',
    'Use the kernel trick (RBF gamma) to learn curved boundaries',
  ],
  prerequisites: ['MA-5', 'ML-2', 'ML-8'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Support Vector', 'Training point closest to the hyperplane that uniquely determines the margin.'),
    GlossaryTerm('Margin', 'Width 2/||w|| separating positive and negative canonical hyperplanes.'),
    GlossaryTerm('Hinge Loss', 'max(0, 1 - y_i*(w^T x_i + b)) penalizing margin violations.'),
    GlossaryTerm('RBF Kernel', 'Radial Basis Function exp(-gamma*||x-x\'||^2) implicitly mapping to infinite dimensions.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
