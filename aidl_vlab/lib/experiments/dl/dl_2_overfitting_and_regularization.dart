import 'package:flutter/material.dart';

import '../../data/models.dart';

/// DL-2 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment dl2Experiment = Experiment(

  id: 34,
  code: 'DL-2',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-2-overfitting-and-regularization',
  title: 'Overfitting and Regularization',
  tagline: 'Tame polynomial variance with L1 and L2 penalties',
  level: 'Intermediate',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.tune_rounded,
  gradient: [Color(0xFFAD1457), Color(0xFF6B0000)],
  aim: 'Fit degree 1-10 polynomials on noisy sine data to diagnose underfitting vs overfitting and test L1/L2 weight penalties.',
  outcomes: [
    'Diagnose underfitting vs overfitting from diverging train and validation loss curves',
    'Apply L1 vs L2 regularization penalties across high-degree polynomials',
    'Tune regularization strength lambda to minimize validation error',
  ],
  prerequisites: ['SC-4', 'ML-2', 'ML-7'],
  unlocks: ['DL-3', 'DL-4'],
  glossary: [
    GlossaryTerm('Overfitting', 'Fitting training noise closely, producing low training loss but high validation loss.'),
    GlossaryTerm('Underfitting', 'Excessive model simplicity failing to capture the underlying signal.'),
    GlossaryTerm('L1 / L2 Regularization', 'Loss penalties lambda*sum|w_i| or lambda*sum(w_i^2) constraining weight magnitude.'),
    GlossaryTerm('Bias-Variance Trade-off', 'Balance between error from simplifying assumptions and sensitivity to training noise.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
