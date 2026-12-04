import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-4 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl4Experiment = Experiment(

  id: 36,
  code: 'DL-4',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-4-cnn-feature-map-visualization-mobilenetv2',
  title: 'CNN Feature Map Visualization (MobileNetV2)',
  tagline: 'Inspect live MobileNetV2 layers and Top-5 classes',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 25,
  icon: Icons.image_search_rounded,
  gradient: [Color(0xFFAD1457), Color(0xFF6B0000)],
  aim: 'Run MobileNetV2 FP16 TFLite inference on bundled photos to inspect Top-5 ImageNet predictions and 5 intermediate convolutional feature-map heatmaps.',
  outcomes: [
    'Preprocess images via square center-crop and [0,255] RGB resizing for MobileNetV2',
    'Interpret spatial vs channel hierarchy from 112x112 early edges to 7x7x320 semantics',
    'Read Top-5 Softmax class probabilities from ImageNet logits',
  ],
  prerequisites: ['MA-1', 'SC-4', 'DL-1', 'DL-2'],
  unlocks: ['DL-5', 'DL-6'],
  glossary: [
    GlossaryTerm('MobileNetV2', 'Lightweight mobile CNN using depthwise separable convolutions and inverted residuals.'),
    GlossaryTerm('Feature Map', '2D spatial activation grid produced by a convolutional filter bank.'),
    GlossaryTerm('Depthwise Separable Conv', 'Factorized convolution splitting spatial filtering from 1x1 channel mixing.'),
    GlossaryTerm('Receptive Field', 'Input image region influencing a single deeper feature-map activation.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
