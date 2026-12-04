import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-4 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st4Experiment = Experiment(

  id: 10,
  code: 'ST-4',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-4-bootstrap-and-permutation-testing',
  title: 'Bootstrap and Permutation Testing',
  tagline: 'Resample data for CIs and exact p-values',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.shuffle_rounded,
  gradient: [Color(0xFF0097A7), Color(0xFF006064)],
  aim: 'Compare Bootstrap resampling (with replacement) for confidence intervals against exact and Monte Carlo Permutation tests (without replacement).',
  outcomes: [
    'Construct 95% percentile bootstrap confidence intervals for means, medians, or ratios',
    'Perform exact or Monte Carlo permutation tests under exchangeability',
    'Apply the Phipson-Smyth (b+1)/(m+1) p-value correction',
  ],
  prerequisites: ['ST-2', 'ST-3'],
  unlocks: ['ML-4'],
  glossary: [
    GlossaryTerm('Bootstrap', 'Resampling with replacement from observed data to estimate sampling variability and CIs.'),
    GlossaryTerm('Permutation Test', 'Nonparametric test shuffling group labels without replacement to form a null distribution.'),
    GlossaryTerm('Percentile CI', 'Confidence interval bounded by the 2.5th and 97.5th percentiles of bootstrap replicates.'),
    GlossaryTerm('Exchangeability', 'Null assumption that group labels carry no information and can be permuted.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
