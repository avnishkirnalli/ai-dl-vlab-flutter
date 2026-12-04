import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-1 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai1Experiment = Experiment(

  id: 40,
  code: 'AI-1',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-1-search-algorithms-visualizer-bfs-dfs-and-a-star',
  title: 'Search Algorithms Visualizer: BFS, DFS and A*',
  tagline: 'Compare uninformed and heuristic graph search',
  level: 'Beginner',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.route_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'Compare BFS, DFS, Greedy Best-First, and A* search on weighted grids to evaluate completeness, optimality, and expanded node counts.',
  outcomes: [
    'Contrast FIFO queue (BFS) vs LIFO stack (DFS) frontier expansion',
    'Design admissible heuristics h(n) preserving A* optimality',
    'Measure node expansions saved by A* over uninformed Dijkstra/BFS',
  ],
  prerequisites: [],
  unlocks: ['AI-2', 'AI-5', 'AI-6'],
  glossary: [
    GlossaryTerm('BFS / DFS', 'Breadth-First (shortest hops) and Depth-First (deepest branch) graph traversals.'),
    GlossaryTerm('Admissible Heuristic', 'Estimate h(n) never overestimating true remaining cost to the goal.'),
    GlossaryTerm('A* Evaluation', 'Priority f(n) = g(n) + h(n) summing path cost so far and heuristic estimate.'),
    GlossaryTerm('Frontier (Open Set)', 'Priority or FIFO/LIFO queue of discovered but unexpanded states.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
