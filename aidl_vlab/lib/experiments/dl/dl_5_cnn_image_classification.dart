import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-5 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl5Experiment = Experiment(

  id: 37,
  code: 'DL-5',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-5-cnn-image-classification',
  title: 'CNN Image Classification',
  tagline: 'Draw digits and shapes for live TFLite conv maps',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 25,
  icon: Icons.draw_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Draw digits or shapes on a touch canvas and classify them live with 4 TFLite CNNs (C1, C2, C3, Shape-C2) while inspecting intermediate conv maps.',
  outcomes: [
    'Downsample 280x280 touch drawings to 28x28 normalized [0,1] grayscale tensors',
    'Compare shallow C1 vs deeper C2/C3 CNN feature-map hierarchies',
    'Evaluate shape vs digit class probability distributions',
  ],
  prerequisites: ['SC-4', 'DL-4'],
  unlocks: ['DL-6'],
  glossary: [
    GlossaryTerm('2D Convolution', 'Sliding learnable kernel computing local weighted sums across an image.'),
    GlossaryTerm('Max Pooling', 'Downsampling operator keeping the strongest activation in each spatial window.'),
    GlossaryTerm('Channel Depth', 'Number of distinct filter feature maps extracted at a convolutional layer.'),
    GlossaryTerm('Logits / Softmax', 'Unnormalized class scores mapped to a probability simplex summing to 1.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
