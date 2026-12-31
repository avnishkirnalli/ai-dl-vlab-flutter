import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_1_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai1Simulation();

/// AI-1 — Independent experiment unit.
/// Aligned to website `SearchSim.tsx` (Search Algorithms Visualizer: BFS, DFS and A*).
const Experiment ai1Experiment = Experiment(
  id: 40,
  code: 'AI-1',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-1-search-algorithms-visualizer-bfs-dfs-and-a-star',
  title: 'Search Algorithms Visualizer: BFS, DFS and A*',
  tagline: 'Compare uninformed and heuristic graph search',
  level: 'Beginner',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.route_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'To compare how breadth-first search, depth-first search and A* explore a grid, and to see what a heuristic buys.',
  outcomes: [
    'Define a search problem: states, initial state, actions, goal test and path cost.',
    'Explain how the frontier and the explored set work in graph search.',
    'Run BFS, DFS and A* by hand and compare nodes explored, path length and path cost.',
    'Explain admissible and consistent heuristics and why they make A* optimal.',
    'Compare the Manhattan and Euclidean heuristics on a 4-move grid.',
  ],
  prerequisites: [],
  unlocks: ['AI-2', 'AI-5', 'AI-6'],
  glossary: [
    GlossaryTerm('BFS / DFS', 'Breadth-First (FIFO queue, shortest hops) and Depth-First (LIFO stack, deepest branch) graph traversals.'),
    GlossaryTerm('Admissible Heuristic', 'Estimate h(n) never overestimating true remaining cost to the goal.'),
    GlossaryTerm('A* Evaluation', 'Priority f(n) = g(n) + h(n) summing path cost so far and heuristic estimate.'),
    GlossaryTerm('Frontier (Open Set)', 'Priority or FIFO/LIFO queue of discovered but unexpanded states.'),
  ],
  theory: [
    TheorySection(
      '1. What a search problem is',
      'A search problem describes a task as moving between states. A state is one situation (here, one cell of the grid). The agent starts in the initial state, applies actions (move up, down, left or right) and stops when the goal test says it has reached the goal. Each move has a step cost, and the path cost is the sum of step costs.\n\nThe frontier is the set of nodes that have been generated but not yet expanded. The explored set holds nodes already expanded. Graph search never re-expands an explored node, so it does not loop in a grid.',
      equation: 'Search problem = (initial state, actions, transition model, goal test, path cost)',
    ),
    TheorySection(
      '2. Uninformed search: BFS, DFS and uniform-cost',
      'Uninformed (blind) search uses only the problem definition, with no hint about where the goal is.\n\n• BFS (breadth-first): frontier is a FIFO queue. It expands all nodes at depth d before depth d+1. Optimal when step costs are equal; O(bᵈ) time and memory.\n• DFS (depth-first): frontier is a LIFO stack. It goes deep along one branch before backing up. Uses O(b·m) memory but is not optimal.\n• Uniform-cost search (Dijkstra): frontier is a priority queue ordered by g(n), optimal for positive step costs.',
    ),
    TheorySection(
      '3. Informed search: greedy best-first and A*',
      'Informed search uses a heuristic h(n), an estimate of the cost from n to the goal.\n\nGreedy search chases the goal and ignores cost so far, so it can take a long path. A* balances both and is optimal when h is well behaved.',
      equation: 'Greedy: f(n) = h(n)     A*: f(n) = g(n) + h(n)',
    ),
    TheorySection(
      '4. Heuristics: admissible and consistent',
      '• Admissible: h(n) ≤ h*(n) for every n (never overestimates true remaining cost).\n• Consistent: h(n) ≤ c(n, n′) + h(n′) for every step n → n′ (triangle inequality).\n\nOn a 4-move grid, Manhattan (|x₁−x₂| + |y₁−y₂|) ≥ Euclidean (√((x₁−x₂)² + (y₁−y₂)²)) everywhere and both are admissible, so Manhattan dominates and usually expands fewer nodes.',
      equation: 'h(n) ≤ c(n, n′) + h(n′)',
    ),
    TheorySection(
      '5. Reading the lab counters',
      '• Nodes explored: nodes taken off the frontier and expanded (lower means more efficient).\n• Path length: number of moves in the path found.\n• Path cost: sum of step costs (equal to length when every step costs 1).',
    ),
    TheorySection(
      'Assumptions and limitations',
      '• A* needs memory for the whole frontier, which can be huge on large problems; IDA* trades time for memory.\n• The quality of A* depends on the heuristic. A weak heuristic makes A* behave like BFS.\n• The lab grid has unit costs and 4 static moves; real maps have varying costs and moving obstacles.',
    ),
    TheorySection(
      'Applications',
      '• Route planning in maps and navigation software.\n• Pathfinding for characters in games and robots in warehouses.\n• Puzzle solving (8-puzzle, Rubik’s cube) and network routing.',
    ),
    TheorySection(
      'Worked example',
      'Start S = (0,0), goal G = (2,2), wall at (1,1), 4 moves, cost 1, Manhattan heuristic.\n• S(0,0): g=0, h=4, f=4\n• (1,0): g=1, h=3, f=4\n• (2,0): g=2, h=2, f=4\n• (2,1): g=3, h=1, f=4\n• G(2,2): g=4, h=0, f=4\n\nEvery node on the optimal path has f = 4, equal to the true shortest cost.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Open the AI-1 simulation, draw a few walls and set the start and goal in opposite corners.',
      'Use Grid Mode with Draw Walls, Move Start, and Move Goal tools.',
    ),
    ProcedureStep(
      'Run BFS and note nodes explored, path length and cost.',
      'Try Auto Run or Step 1 Node to watch FIFO level-by-level expansion.',
    ),
    ProcedureStep(
      'Run DFS on the same maze and note the same three numbers.',
      'Compare how DFS dives deep and can return a longer path.',
    ),
    ProcedureStep(
      'Run A* with Manhattan, then with Euclidean, and note the numbers.',
      'Verify Manhattan explores fewer or equal nodes while keeping the optimal cost.',
    ),
    ProcedureStep(
      'Add a long wall between start and goal and repeat all runs.',
      'Use the U-Barrier or Maze presets for quick comparisons.',
    ),
    ProcedureStep(
      'Record which algorithm explored the fewest nodes and which gave the shortest path.',
      'Compare Tree Mode as well to inspect exact frontier order.',
    ),
  ],
  preTest: [
    Question(
      'Which search uses a FIFO queue for its frontier?',
      ['BFS', 'DFS', 'Greedy best-first', 'Hill climbing'],
      0,
      'BFS expands the oldest frontier node first.',
    ),
    Question(
      'A* ranks nodes by which value?',
      ['g(n) only', 'h(n) only', 'g(n) + h(n)', 'g(n) − h(n)'],
      2,
      'A* adds cost so far and estimated cost to go.',
    ),
    Question(
      'What does a heuristic h(n) estimate?',
      [
        'Cost from the start to n',
        'Memory used',
        'Number of walls',
        'Cost from n to the goal',
      ],
      3,
      'h estimates the remaining cost to the goal.',
    ),
    Question(
      'Which search uses a stack (LIFO) for its frontier?',
      ['BFS', 'A*', 'DFS', 'Dijkstra'],
      2,
      'DFS always expands the newest node first.',
    ),
    Question(
      'What is the Manhattan distance between (0,0) and (3,4)?',
      ['5', '7', '12', '1'],
      1,
      '3 + 4 = 7.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'The set of all states reachable from the initial state is the',
      ['goal test', 'frontier', 'heuristic', 'state space'],
      3,
      'This is the definition of the state space.',
    ),
    Question(
      'The frontier contains nodes that are',
      [
        'generated but not yet expanded',
        'already expanded',
        'walls',
        'the goal only',
      ],
      0,
      'Frontier = waiting nodes.',
    ),
    Question(
      'BFS is optimal when',
      [
        'all step costs are equal',
        'step costs differ widely',
        'the grid has no walls only',
        'h is admissible',
      ],
      0,
      'BFS minimises the number of steps.',
    ),
    Question(
      'Which of these is an informed search algorithm?',
      ['BFS', 'DFS', 'Random walk', 'A*'],
      3,
      'A* uses a heuristic.',
    ),
    Question(
      'A heuristic is admissible if it',
      [
        'is always zero',
        'never overestimates the true cost to the goal',
        'always overestimates',
        'is computed from the path',
      ],
      1,
      'Admissible means optimistic.',
    ),
    Question(
      'Greedy best-first search orders nodes by',
      ['g(n)', 'g(n) + h(n)', 'h(n)', 'depth'],
      2,
      'f(n) = h(n) for greedy search.',
    ),
    Question(
      'Which heuristic is natural for a 4-move grid?',
      ['Cosine similarity', 'Hamming distance', 'Manhattan distance', 'Number of walls'],
      2,
      'It counts the minimum horizontal plus vertical moves.',
    ),
    Question(
      'Uniform-cost search expands the node with the lowest',
      ['h(n)', 'g(n)', 'depth', 'f(n) = h(n)'],
      1,
      'It orders the frontier by cost so far.',
    ),
    Question(
      'A search algorithm is complete if it',
      [
        'is fast',
        'uses little memory',
        'always finds a solution when one exists',
        'always finds the cheapest solution',
      ],
      2,
      'This is completeness.',
    ),
    Question(
      'BFS needs a lot of memory mainly because it',
      ['stores the whole frontier', 'stores walls', 'recomputes h', 'uses recursion'],
      0,
      'The frontier grows like bᵈ.',
    ),
  ],
  references: [
    Reference('Russell and Norvig (2021). Artificial Intelligence: A Modern Approach, 4th ed., Ch. 3.', 'Pearson'),
    Reference('Hart, Nilsson & Raphael (1968). A formal basis for the heuristic determination of minimum cost paths.', 'IEEE Trans. SSC 4(2):100–107'),
    Reference('Dijkstra (1959). A note on two problems in connexion with graphs.', 'Numerische Mathematik 1:269–271'),
    Reference('Korf (1985). Depth-first iterative-deepening.', 'Artificial Intelligence 27(1):97–109'),
    Reference('Cormen et al. (2022). Introduction to Algorithms, 4th ed., Ch. 20.', 'MIT Press'),
  ],
);
