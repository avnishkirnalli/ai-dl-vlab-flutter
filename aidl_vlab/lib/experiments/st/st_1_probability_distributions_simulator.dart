import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-1 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st1Experiment = Experiment(

  id: 7,
  code: 'ST-1',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-1-probability-distributions-simulator',
  title: 'Probability Distributions Simulator',
  tagline: 'Explore Normal, Binomial, Poisson, and Exponential laws',
  level: 'Beginner',
  topic: 'Statistics',
  minutes: 20,
  icon: Icons.bar_chart_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Compute and visualize probability densities, mass functions, and interval probabilities for Normal, Binomial, Poisson, and Exponential distributions.',
  outcomes: [
    'Distinguish continuous PDFs from discrete PMFs',
    'Compute Normal tail/interval probabilities and Binomial/Poisson event probabilities',
    'Relate distribution parameters to mean and variance',
  ],
  prerequisites: ['MA-3'],
  unlocks: ['ST-2', 'ST-5', 'ST-9', 'ML-8', 'AI-3', 'AI-4'],
  glossary: [
    GlossaryTerm('PDF', 'Probability Density Function f(x) whose integral over an interval gives probability.'),
    GlossaryTerm('PMF', 'Probability Mass Function P(X = k) giving exact probabilities for discrete outcomes.'),
    GlossaryTerm('CDF', 'Cumulative Distribution Function F(x) = P(X <= x).'),
    GlossaryTerm('Expected Value', 'Probability-weighted long-run mean E[X] of a random variable.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
