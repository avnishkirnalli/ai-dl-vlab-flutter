import 'package:flutter/material.dart';

import '../../data/models.dart';

/// MA-2 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment ma2Experiment = Experiment(

  id: 2,
  code: 'MA-2',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-2-numerical-methods-bisection-and-newton-raphson',
  title: 'Numerical Methods: Bisection and Newton-Raphson',
  tagline: 'Bracket and tangent root-finding side by side',
  level: 'Beginner',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.functions_rounded,
  gradient: [Color(0xFF3949AB), Color(0xFF1A237E)],
  aim: 'Compare bracketed Bisection and tangent-based Newton-Raphson root finding across smooth and pathological equations.',
  outcomes: [
    'Apply sign-change bracketing in Bisection and analyze its linear halving convergence',
    'Trace Newton-Raphson tangent steps and explain quadratic convergence',
    'Diagnose root-finding failures: zero derivative, 2-cycles, and floating-point floor',
  ],
  prerequisites: [],
  unlocks: ['MA-3'],
  glossary: [
    GlossaryTerm('Bracketing Interval', 'Closed interval [a,b] where f(a) and f(b) have opposite signs, guaranteeing a root for continuous f.'),
    GlossaryTerm('Newton-Raphson Step', 'Iterative update x_{n+1} = x_n - f(x_n)/f\'(x_n) using the tangent intercept.'),
    GlossaryTerm('Quadratic Convergence', 'Error shrinks roughly proportionally to the square of the previous error near a simple root.'),
    GlossaryTerm('Machine Epsilon', 'Smallest floating-point step (~2.2e-16 in IEEE-754 double) limiting achievable root tolerance.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
