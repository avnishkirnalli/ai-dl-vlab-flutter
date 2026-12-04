import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-1 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl1Experiment = Experiment(

  id: 33,
  code: 'DL-1',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-1-optimizers-and-learning-rate-comparison',
  title: 'Optimizers and Learning Rate Comparison',
  tagline: 'Compare SGD, Momentum, RMSProp, and Adam',
  level: 'Intermediate',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.speed_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Animate SGD, Momentum, RMSProp, and Adam on a non-convex 2D surface and compare their ranked final losses.',
  outcomes: [
    'Compare step trajectories of SGD, Momentum, RMSProp, and Adam',
    'Tune learning rate and training steps to balance speed vs oscillation',
    'Explain adaptive per-parameter step scaling in RMSProp and Adam',
  ],
  prerequisites: ['MA-5', 'ST-7', 'SC-4'],
  unlocks: ['DL-3', 'DL-4', 'DL-7', 'AI-8'],
  glossary: [
    GlossaryTerm('SGD', 'Stochastic Gradient Descent updating weights along the raw negative gradient.'),
    GlossaryTerm('RMSProp', 'Divides gradient steps by an exponential moving average of squared gradients.'),
    GlossaryTerm('Momentum', 'Exponentially smoothed gradient velocity that accelerates through ravines.'),
    GlossaryTerm('Non-Convex Surface', 'Loss landscape with ripples or local basins where optimizer choice strongly affects final loss.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
