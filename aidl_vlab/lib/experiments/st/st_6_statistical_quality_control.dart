import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-6 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st6Experiment = Experiment(

  id: 12,
  code: 'ST-6',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-6-statistical-quality-control',
  title: 'Statistical Quality Control',
  tagline: 'Monitor process shifts with X-bar and R charts',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.query_stats_rounded,
  gradient: [Color(0xFF0097A7), Color(0xFF006064)],
  aim: 'Monitor process mean and variability with Shewhart X-bar and R control charts, 3-sigma limits, shift injection, and Average Run Length (ARL).',
  outcomes: [
    'Compute 3-sigma X-bar and R control limits using ASTM constants',
    'Detect out-of-control shifts and measure empirical detection delay',
    'Compare theoretical ARL_1 = 1/p against simulated run lengths',
  ],
  prerequisites: ['ST-2', 'ST-3'],
  unlocks: ['ML-5'],
  glossary: [
    GlossaryTerm('Control Limits', 'LCL/UCL bounds set at +/-3 standard errors from the centerline to separate common vs special causes.'),
    GlossaryTerm('Subgroup Range (R)', 'Difference between maximum and minimum measurement within a rational subgroup.'),
    GlossaryTerm('Average Run Length (ARL)', 'Expected number of subgroups until a chart triggers an out-of-control signal.'),
    GlossaryTerm('Process Shift (delta)', 'Sustained mean displacement expressed in units of process standard deviation sigma_0.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
