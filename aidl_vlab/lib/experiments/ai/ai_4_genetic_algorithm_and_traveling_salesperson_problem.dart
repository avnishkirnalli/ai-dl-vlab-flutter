import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-4 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai4Experiment = Experiment(

  id: 43,
  code: 'AI-4',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-4-genetic-algorithm-and-traveling-salesperson-problem',
  title: 'Genetic Algorithm and Traveling Salesperson Problem',
  tagline: 'Evolve tours via selection, crossover, and mutation',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.biotech_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'Evolve near-optimal Traveling Salesperson tours using population fitness, tournament/roulette selection, order crossover, and swap mutation.',
  outcomes: [
    'Encode valid TSP permutations and evaluate inverse tour-length fitness',
    'Apply order crossover (OX) without creating duplicate cities',
    'Balance selection pressure, mutation rate, and elitism against premature convergence',
  ],
  prerequisites: ['MA-5', 'ST-1', 'SC-6', 'AI-2'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Chromosome', 'Encoded candidate solution (here a permutation of cities).'),
    GlossaryTerm('Order Crossover (OX)', 'Permutation-safe recombination preserving a parent slice and relative city order.'),
    GlossaryTerm('Mutation', 'Random local perturbation (e.g., 2-opt or swap) maintaining population diversity.'),
    GlossaryTerm('Elitism', 'Copying top-fitness individuals unchanged into the next generation.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
