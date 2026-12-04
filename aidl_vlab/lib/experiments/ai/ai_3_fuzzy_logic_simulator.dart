import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-3 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai3Experiment = Experiment(

  id: 42,
  code: 'AI-3',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-3-fuzzy-logic-simulator',
  title: 'Fuzzy Logic Simulator',
  tagline: 'Membership functions, Mamdani rules, and defuzzification',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.waves_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'Design fuzzy membership functions, Mamdani IF-THEN rule bases, and centroid defuzzification for continuous control systems.',
  outcomes: [
    'Fuzzify crisp inputs using triangular, trapezoidal, or Gaussian membership curves',
    'Combine rule antecedents with fuzzy AND/OR operators',
    'Convert aggregated fuzzy outputs back to crisp actions via centroid defuzzification',
  ],
  prerequisites: ['ST-1', 'SC-6'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Membership Function', 'Curve mapping crisp values into partial truth degrees in [0, 1].'),
    GlossaryTerm('Fuzzification', 'Evaluating membership degrees for crisp sensor inputs across linguistic terms.'),
    GlossaryTerm('Mamdani Inference', 'Rule evaluation clipping or scaling output fuzzy sets by rule firing strength.'),
    GlossaryTerm('Defuzzification', 'Computing a single crisp output (e.g., center of gravity) from an aggregated fuzzy set.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
