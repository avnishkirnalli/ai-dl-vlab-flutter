import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-2 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai2Experiment = Experiment(

  id: 41,
  code: 'AI-2',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-2-constraint-satisfaction-problems',
  title: 'Constraint Satisfaction Problems',
  tagline: 'Backtracking, forward checking, and arc consistency',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.extension_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'Solve Constraint Satisfaction Problems (map coloring, N-Queens, Sudoku) using backtracking, MRV heuristics, forward checking, and AC-3 arc consistency.',
  outcomes: [
    'Formulate problems with variables, finite domains, and constraints',
    'Eliminate dead-end branches early via Forward Checking and AC-3',
    'Speed search with Minimum Remaining Values (MRV) variable ordering',
  ],
  prerequisites: ['AI-1'],
  unlocks: ['AI-4', 'AI-7'],
  glossary: [
    GlossaryTerm('CSP', 'Constraint Satisfaction Problem defined by variables, domains, and relational constraints.'),
    GlossaryTerm('Arc Consistency (AC-3)', 'Pruning domain values lacking any consistent partner across constraint edges.'),
    GlossaryTerm('MRV Heuristic', 'Choosing the variable with fewest legal values left (fail-first principle).'),
    GlossaryTerm('Forward Checking', 'Immediately removing conflicting values from unassigned neighbors after a choice.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
