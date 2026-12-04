import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-3 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st3Experiment = Experiment(

  id: 9,
  code: 'ST-3',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-3-hypothesis-testing-and-statistical-power',
  title: 'Hypothesis Testing and Statistical Power',
  tagline: 'Test claims, p-values, alpha, and Type I/II errors',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.fact_check_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Run a guided hypothesis test and 100-study power simulation to connect p-values, significance level alpha, Type I/II errors, and sample size.',
  outcomes: [
    'Compute a two-sided one-proportion z-statistic and p-value',
    'Distinguish Type I false alarms (alpha) from Type II misses (beta)',
    'Measure how sample size n and alpha drive statistical power',
  ],
  prerequisites: ['ST-2'],
  unlocks: ['ST-4', 'ST-6', 'ST-7', 'ML-2'],
  glossary: [
    GlossaryTerm('Null Hypothesis (H0)', 'Baseline claim tested against sample evidence until contradicted.'),
    GlossaryTerm('p-value', 'Probability of observing data at least as extreme as the sample assuming H0 is true.'),
    GlossaryTerm('Type I Error (alpha)', 'Incorrectly rejecting a true null hypothesis (false alarm).'),
    GlossaryTerm('Statistical Power', '1 - beta: probability of correctly rejecting a false null hypothesis.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
