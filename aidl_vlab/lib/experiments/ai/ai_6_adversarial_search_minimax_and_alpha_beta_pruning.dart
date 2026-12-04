import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-6 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai6Experiment = Experiment(

  id: 45,
  code: 'AI-6',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-6-adversarial-search-minimax-and-alpha-beta-pruning',
  title: 'Adversarial Search: Minimax and Alpha-Beta Pruning',
  tagline: 'Prune two-player game trees without losing optimality',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.castle_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'Search zero-sum two-player game trees with Minimax and prune redundant subtrees using Alpha-Beta bounds.',
  outcomes: [
    'Propagate MAX and MIN backed-up values from terminal game states',
    'Trace alpha (MAX lower bound) and beta (MIN upper bound) cutoffs',
    'See why move ordering maximizes Alpha-Beta pruning efficiency',
  ],
  prerequisites: ['AI-1'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Minimax', 'Adversarial search assuming the opponent minimizes the maximizing player\'s utility.'),
    GlossaryTerm('Alpha-Beta Pruning', 'Exact optimization skipping branches proven worse than already examined moves.'),
    GlossaryTerm('Ply', 'One single move (half-turn) by either player in a game tree.'),
    GlossaryTerm('Evaluation Function', 'Heuristic state scorer applied at depth-limited non-terminal game nodes.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
