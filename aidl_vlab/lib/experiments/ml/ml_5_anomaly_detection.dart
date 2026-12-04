import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-5 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml5Experiment = Experiment(

  id: 26,
  code: 'ML-5',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-5-anomaly-detection',
  title: 'Anomaly Detection',
  tagline: 'Spot outliers via Isolation Forest & Z-scores',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.radar_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Detect rare anomalies using Z-scores, Mahalanobis distance, Local Outlier Factor (LOF), and Isolation Forest path lengths.',
  outcomes: [
    'Contrast global statistical thresholds with density-based LOF scores',
    'Explain why Isolation Forests isolate anomalies in fewer random splits',
    'Tune contamination thresholds under precision-recall trade-offs',
  ],
  prerequisites: ['ST-5', 'ST-6', 'ST-9', 'ML-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Isolation Forest', 'Tree ensemble scoring anomalies by how few random splits isolate a point.'),
    GlossaryTerm('Local Outlier Factor', 'Density-ratio score flagging points sparser than their k nearest neighbors.'),
    GlossaryTerm('Contamination Rate', 'Expected fraction of anomalies used to calibrate decision thresholds.'),
    GlossaryTerm('False Alarm Rate', 'Proportion of normal observations erroneously flagged as anomalies.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
