import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-7 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl7Experiment = Experiment(

  id: 39,
  code: 'DL-7',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-7-transformer-attention-mechanism-visualizer',
  title: 'Transformer Attention Mechanism Visualizer',
  tagline: 'Predict [MASK] tokens and inspect 4 attention heads',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 30,
  icon: Icons.hub_outlined,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Run a live TFLite Tiny Masked Language Model ([1,12] tokens) to predict [MASK] words and visualize 4 self-attention heads with adjustable temperature.',
  outcomes: [
    'Tokenize text with [CLS], [MASK], [SEP], [PAD], and [UNK] IDs into fixed-length sequences',
    'Predict masked tokens from contextual transformer logits and substitute predictions',
    'Inspect how attention temperature sharpens or softens 12x12 head weights',
  ],
  prerequisites: ['MA-6', 'ST-8', 'SC-4', 'DL-1'],
  unlocks: ['AI-8'],
  glossary: [
    GlossaryTerm('Self-Attention', 'Mechanism weighting every token against all others via scaled dot-product similarity.'),
    GlossaryTerm('Masked LM ([MASK])', 'Pretraining task predicting hidden tokens from bidirectional context.'),
    GlossaryTerm('Attention Head', 'Independent projection subspace capturing distinct syntactic or semantic relations.'),
    GlossaryTerm('Temperature', 'Softmax scaling divisor controlling attention sharpness vs uniformity.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
