import 'package:flutter/material.dart';

import '../../data/models.dart';

/// MA-3 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment ma3Experiment = Experiment(

  id: 3,
  code: 'MA-3',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-3-calculus-and-gradient-descent',
  title: 'Calculus and Gradient Descent',
  tagline: 'Follow slopes and momentum down a quartic well',
  level: 'Beginner',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.trending_down_rounded,
  gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  aim: 'Explore 1D gradient descent with Polyak momentum on a quartic double-well objective exhibiting a ridge, local trap, and global minimum.',
  outcomes: [
    'Predict descent direction and step size from f\'(x) and learning rate eta',
    'Observe how momentum beta escapes shallow local minima',
    'Verify the curvature stability limit eta < 2/L for smooth convergence',
  ],
  prerequisites: ['MA-2'],
  unlocks: ['MA-5', 'MA-6', 'ST-1', 'ST-8', 'SC-2', 'SC-4', 'ML-7', 'AI-5'],
  glossary: [
    GlossaryTerm('Gradient', 'Derivative f\'(x) measuring slope; gradient descent moves opposite to it.'),
    GlossaryTerm('Learning Rate (eta)', 'Step-size multiplier controlling convergence speed vs oscillation or divergence.'),
    GlossaryTerm('Polyak Momentum', 'Velocity accumulation v_{k+1} = beta*v_k - eta*f\'(x_k) that smooths oscillations and crosses ridges.'),
    GlossaryTerm('Local Minimum', 'Point with zero slope and positive curvature whose value is higher than the global minimum.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
