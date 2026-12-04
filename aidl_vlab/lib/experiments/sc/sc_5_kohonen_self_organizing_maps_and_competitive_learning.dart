import 'package:flutter/material.dart';

import '../../data/models.dart';

/// SC-5 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment sc5Experiment = Experiment(

  id: 20,
  code: 'SC-5',
  stage: StageId.sc,
  simStatus: SimStatus.comingSoon,
  slug: 'sc-5-kohonen-self-organizing-maps-and-competitive-learning',
  title: 'Kohonen Self-Organizing Maps and Competitive Learning',
  tagline: 'Topology-preserving winner-take-all maps',
  level: 'Intermediate',
  topic: 'Soft Computing',
  minutes: 25,
  icon: Icons.blur_circular_rounded,
  gradient: [Color(0xFFF4511E), Color(0xFFBF360C)],
  aim: 'Train Kohonen Self-Organizing Maps (SOM) using winner-take-all competition and neighborhood cooperation to project topology onto a 2D grid.',
  outcomes: [
    'Identify the Best Matching Unit (BMU) by Euclidean prototype distance',
    'Apply decaying neighborhood kernels to preserve input topology',
    'Interpret U-Matrix cluster boundaries on a 2D SOM lattice',
  ],
  prerequisites: ['MA-1', 'SC-3'],
  unlocks: ['ML-10'],
  glossary: [
    GlossaryTerm('Best Matching Unit (BMU)', 'SOM lattice neuron whose weight vector is closest to the input sample.'),
    GlossaryTerm('Neighborhood Function', 'Gaussian kernel centered at the BMU pulling nearby grid prototypes toward the input.'),
    GlossaryTerm('Competitive Learning', 'Unsupervised scheme where output neurons compete to represent each pattern.'),
    GlossaryTerm('U-Matrix', 'Unified distance matrix visualizing inter-neuron distances to reveal cluster borders.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
