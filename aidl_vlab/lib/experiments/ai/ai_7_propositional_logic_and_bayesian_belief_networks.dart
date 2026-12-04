import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-7 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai7Experiment = Experiment(

  id: 46,
  code: 'AI-7',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-7-propositional-logic-and-bayesian-belief-networks',
  title: 'Propositional Logic and Bayesian Belief Networks',
  tagline: 'Combine SAT resolution with causal DAG inference',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.schema_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'Perform propositional resolution inference alongside exact probabilistic querying on directed Bayesian Belief Networks.',
  outcomes: [
    'Convert propositional formulas to CNF and test entailment by resolution',
    'Read conditional independence and d-separation from a Bayesian DAG',
    'Compute posterior beliefs via variable elimination given evidence',
  ],
  prerequisites: ['ST-5', 'AI-2'],
  unlocks: [],
  glossary: [
    GlossaryTerm('CNF', 'Conjunctive Normal Form: a conjunction of disjunctive literal clauses.'),
    GlossaryTerm('Resolution Rule', 'Sound inference combining (A v B) and (~B v C) into (A v C).'),
    GlossaryTerm('Bayesian Network', 'Directed acyclic graph encoding joint probability via conditional probability tables.'),
    GlossaryTerm('D-Separation', 'Graphical criterion determining conditional independence given observed evidence.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
