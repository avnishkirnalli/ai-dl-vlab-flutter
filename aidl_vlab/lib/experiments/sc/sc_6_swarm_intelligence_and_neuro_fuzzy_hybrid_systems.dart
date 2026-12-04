import 'package:flutter/material.dart';

import '../../data/models.dart';

/// SC-6 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment sc6Experiment = Experiment(

  id: 21,
  code: 'SC-6',
  stage: StageId.sc,
  simStatus: SimStatus.comingSoon,
  slug: 'sc-6-swarm-intelligence-and-neuro-fuzzy-hybrid-systems',
  title: 'Swarm Intelligence and Neuro-Fuzzy Hybrid Systems',
  tagline: 'Combine PSO swarm search with ANFIS tuning',
  level: 'Advanced',
  topic: 'Soft Computing',
  minutes: 25,
  icon: Icons.grain_rounded,
  gradient: [Color(0xFFE65100), Color(0xFFBF360C)],
  aim: 'Combine Particle Swarm Optimization (PSO) with Adaptive Neuro-Fuzzy Inference Systems (ANFIS) for hybrid black-box optimization and modeling.',
  outcomes: [
    'Simulate PSO velocity updates balancing personal best (pbest) and global best (gbest)',
    'Trace the 5-layer ANFIS architecture fusing fuzzy rules with gradient tuning',
    'Compare swarm search against gradient-based hybrids on multimodal problems',
  ],
  prerequisites: ['MA-5', 'SC-4'],
  unlocks: ['AI-3', 'AI-4'],
  glossary: [
    GlossaryTerm('Particle Swarm (PSO)', 'Population optimizer moving particles via inertia, cognitive (pbest), and social (gbest) pulls.'),
    GlossaryTerm('ANFIS', 'Adaptive Neuro-Fuzzy Inference System learning Sugeno fuzzy parameters via hybrid least-squares/backprop.'),
    GlossaryTerm('Swarm Intelligence', 'Emergent problem-solving from simple decentralized agents.'),
    GlossaryTerm('Exploration vs Exploitation', 'Trade-off between global search breadth and local refinement around best solutions.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
