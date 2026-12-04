import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-6 — Independent experiment unit.
/// Planned target: precomputed. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl6Experiment = Experiment(

  id: 38,
  code: 'DL-6',
  stage: StageId.dl,
  simStatus: SimStatus.precomputed,
  slug: 'dl-6-inception-resnet-feature-visualization',
  title: 'Inception-ResNet Feature Visualization',
  tagline: 'Browse precomputed multi-depth Inception-ResNet maps',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.call_split_rounded,
  gradient: [Color(0xFFAD1457), Color(0xFF6B0000)],
  aim: 'Inspect precomputed Inception-ResNet-v2 feature-map montages across Early, Middle, and Late layers alongside Top-5 ImageNet predictions.',
  outcomes: [
    'Distinguish precomputed demonstration visualizations from live on-device TFLite inference',
    'Compare multi-branch Inception filters and residual skip connections across depths',
    'Track spatial contraction vs channel expansion (192 -> 1088 -> 2080 channels)',
  ],
  prerequisites: ['DL-4', 'DL-5'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Inception Module', 'Parallel multi-scale 1x1, 3x3, and 5x5 convolution branches concatenated along channels.'),
    GlossaryTerm('Residual Skip', 'Shortcut y = F(x) + x preserving gradient flow in very deep networks.'),
    GlossaryTerm('Channel Montage', 'Grid image displaying the highest-variance activation channels of a layer.'),
    GlossaryTerm('Precomputed Demonstration', 'Honesty label indicating static offline-extracted model artifacts rather than live inference.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
