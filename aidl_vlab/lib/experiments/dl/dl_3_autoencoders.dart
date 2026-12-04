import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-3 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl3Experiment = Experiment(

  id: 35,
  code: 'DL-3',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-3-autoencoders',
  title: 'Autoencoders',
  tagline: 'Compress MNIST digits and flag anomalies via TFLite',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 25,
  icon: Icons.filter_center_focus_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Run 9 real MNIST TFLite autoencoders across bottleneck sizes (2, 8, 32) and variants (Linear, ReLU, DAE) to inspect latent codes and anomaly thresholds.',
  outcomes: [
    'Relate bottleneck dimension to reconstruction fidelity vs compression',
    'Compare Linear, ReLU, and Denoising (DAE) autoencoder reconstructions',
    'Detect out-of-distribution Fashion-MNIST anomalies via MSE thresholds',
  ],
  prerequisites: ['MA-1', 'SC-4', 'DL-1', 'DL-2'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Encoder / Decoder', 'Sub-networks compressing input x into latent code z and reconstructing x_hat from z.'),
    GlossaryTerm('Bottleneck', 'Low-dimensional latent layer forcing compact representation learning.'),
    GlossaryTerm('Denoising Autoencoder', 'Model trained to recover clean targets from corrupted inputs.'),
    GlossaryTerm('Reconstruction Error', 'Mean squared pixel difference between input and output used for anomaly scoring.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
