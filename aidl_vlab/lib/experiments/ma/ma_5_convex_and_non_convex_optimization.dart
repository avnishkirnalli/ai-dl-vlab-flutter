import 'package:flutter/material.dart';

import '../../data/models.dart';

/// MA-5 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment ma5Experiment = Experiment(

  id: 5,
  code: 'MA-5',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-5-convex-and-non-convex-optimization',
  title: 'Convex and Non-Convex Optimization',
  tagline: 'Race GD, Momentum, and Adam on 2D surfaces',
  level: 'Advanced',
  topic: 'Mathematics',
  minutes: 25,
  icon: Icons.terrain_rounded,
  gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  aim: 'Compare Gradient Descent, Momentum, and Adam trajectories across convex bowls, saddles, Rosenbrock valleys, and multimodal Rastrigin surfaces.',
  outcomes: [
    'Contrast optimization behavior on convex vs non-convex 2D landscapes',
    'Explain how Adam combines first and second gradient moments',
    'Diagnose saddle-point stalls and multi-start sensitivity',
  ],
  prerequisites: ['MA-3'],
  unlocks: ['SC-6', 'ML-9', 'DL-1', 'AI-4'],
  glossary: [
    GlossaryTerm('Convex Function', 'Bowl-shaped function where every local minimum is guaranteed to be a global minimum.'),
    GlossaryTerm('Saddle Point', 'Stationary point with zero gradient that curves upward in some directions and downward in others.'),
    GlossaryTerm('Rosenbrock Valley', 'Classic non-convex curved canyon test surface with slow gradient-descent progress.'),
    GlossaryTerm('Adam Optimizer', 'Adaptive Moment Estimation combining bias-corrected gradient mean and squared-gradient scaling.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
