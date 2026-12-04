import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-4 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml4Experiment = Experiment(

  id: 25,
  code: 'ML-4',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-4-missing-data-imputation',
  title: 'Missing Data Imputation',
  tagline: 'Handle MCAR/MAR/MNAR with KNN & MICE',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.healing_rounded,
  gradient: [Color(0xFF558B2F), Color(0xFF33691E)],
  aim: 'Compare missing-data mechanisms (MCAR, MAR, MNAR) and imputation methods from mean/median to KNN and iterative MICE.',
  outcomes: [
    'Diagnose MCAR, MAR, and MNAR missingness patterns',
    'Compare distortion from single-value vs multivariate MICE imputation',
    'Add missingness indicator masks inside leak-free pipelines',
  ],
  prerequisites: ['ST-4', 'ST-7', 'ML-2'],
  unlocks: ['ML-6', 'ML-11'],
  glossary: [
    GlossaryTerm('MCAR / MAR / MNAR', 'Missing Completely At Random, Missing At Random, and Missing Not At Random.'),
    GlossaryTerm('MICE', 'Multivariate Imputation by Chained Equations modeling each missing feature iteratively.'),
    GlossaryTerm('KNN Imputation', 'Filling missing entries using weighted values from the k nearest complete neighbors.'),
    GlossaryTerm('Missingness Indicator', 'Binary feature flagging whether a value was originally absent.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
