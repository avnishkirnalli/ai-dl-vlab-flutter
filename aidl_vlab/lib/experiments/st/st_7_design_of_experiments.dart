import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-7 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st7Experiment = Experiment(

  id: 13,
  code: 'ST-7',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-7-design-of-experiments',
  title: 'Design of Experiments',
  tagline: 'Run replicated 2^k factorial designs and ANOVA',
  level: 'Advanced',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.grid_view_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Design replicated 2^k factorial experiments with randomized runs, main-effects/interaction plots, and 1-df ANOVA F-tests.',
  outcomes: [
    'Contrast full-factorial 2^k designs against one-factor-at-a-time testing',
    'Interpret non-parallel lines in an interaction plot',
    'Read SS, df, MS, F, and p-values in a replicated factorial ANOVA table',
  ],
  prerequisites: ['ST-3'],
  unlocks: ['ML-4', 'DL-1'],
  glossary: [
    GlossaryTerm('Factorial Design (2^k)', 'Experiment testing all combinations of k factors at Low (-1) and High (+1) levels.'),
    GlossaryTerm('Main Effect', 'Average response change when moving one factor from Low to High.'),
    GlossaryTerm('Interaction Effect', 'Case where one factor\'s effect depends on the level of another factor.'),
    GlossaryTerm('Pure Error', 'Within-cell variation across replicates used as the denominator MS_E in ANOVA F-tests.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
