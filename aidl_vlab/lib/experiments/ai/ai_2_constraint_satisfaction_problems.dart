import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_2_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai2Simulation();

/// AI-2 — Independent experiment unit.
const Experiment ai2Experiment = Experiment(
  id: 41,
  code: 'AI-2',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-2-constraint-satisfaction-problems',
  title: 'Constraint Satisfaction Problems',
  tagline: 'Backtracking, forward checking, and arc consistency',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.extension_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'Solve Sudoku and exam scheduling problems by assigning values to variables, and compare how backtracking, MRV + degree ordering, forward checking, and AC-3 arc consistency prune the search.',
  outcomes: [
    'Formulate problems with variables, finite domains, and relational constraints',
    'Eliminate dead-end branches early via Forward Checking and AC-3',
    'Speed search with Minimum Remaining Values (MRV) and degree heuristics',
  ],
  prerequisites: ['AI-1'],
  unlocks: ['AI-4', 'AI-7'],
  glossary: [
    GlossaryTerm(
      'CSP',
      'Constraint Satisfaction Problem defined by variables, domains, and relational constraints.',
    ),
    GlossaryTerm(
      'Arc Consistency (AC-3)',
      'Pruning domain values lacking any consistent partner across constraint edges.',
    ),
    GlossaryTerm(
      'MRV Heuristic',
      'Choosing the variable with fewest legal values left (fail-first principle).',
    ),
    GlossaryTerm(
      'Forward Checking',
      'Immediately removing conflicting values from unassigned neighbors after a choice.',
    ),
  ],
  theory: [
    TheorySection(
      'CSP Formulation (Variables, Domains, Constraints)',
      'A Constraint Satisfaction Problem is defined by a triple (X, D, C), where X is a finite set of variables, D maps each variable X_i to its finite domain of allowed values, and C specifies unary or binary constraints restricting valid combinations. In 9x9 Sudoku, X has 81 cells with D_i = {1..9} and pairwise inequality constraints across every row, column, and 3x3 box.',
      equation: 'CSP = (X, D, C),   C_ij : D_i x D_j -> {true, false}',
      equationCaption:
          'A solution is a complete assignment satisfying every constraint in C.',
    ),
    TheorySection(
      'Backtracking and Variable Ordering (MRV & Degree)',
      'Chronological backtracking assigns one unassigned variable at a time and checks consistency against already-assigned neighbors, undoing choices when a domain runs out of valid values. Variable ordering strongly affects search cost: Minimum Remaining Values (MRV) picks the unassigned variable with fewest legal values remaining, and the degree heuristic breaks ties by choosing the variable constraining the most unassigned neighbors.',
      equation: 'X* = argmin_{X_i unassigned} |legal(D_i)|',
      equationCaption:
          'Fail-first MRV detects dead ends near the top of the search tree.',
    ),
    TheorySection(
      'Forward Checking',
      'Instead of waiting until a neighbor is chosen, Forward Checking immediately prunes any value from each unassigned neighbor\'s domain that conflicts with the newly assigned variable X_i = v. If any neighbor\'s domain becomes empty, the solver backtracks right away and restores pruned candidates via a trail.',
      equation: 'D_j <- { y in D_j | C_ij(v, y) = true }   for neighbors j of i',
      equationCaption:
          'One-step lookahead detects immediate domain wipeouts without full propagation.',
    ),
    TheorySection(
      'Arc Consistency (AC-3) and MAC',
      'A directed arc (X_i, X_j) is arc-consistent if every x in D_i has at least one supporting y in D_j satisfying C_ij(x, y). AC-3 iteratively revises queued arcs and re-queues incoming arcs (X_k, X_i) whenever D_i shrinks. Maintaining Arc Consistency (MAC) runs AC-3 after every variable assignment; standalone AC-3 can narrow domains or prove unsatisfiability, though search is still required when multiple consistent values remain.',
      equation: 'revise(X_i, X_j): remove x in D_i if no y in D_j satisfies C_ij(x, y)',
      equationCaption:
          'MAC propagates domain reductions transitively across the constraint graph.',
    ),
  ],
  preTest: [
    Question(
      'Which three components define a finite Constraint Satisfaction Problem (CSP)?',
      [
        'Variables, finite domains, and constraints',
        'States, rewards, and discount factors',
        'Weights, biases, and activation functions',
        'Centroids, clusters, and inertia',
      ],
      0,
      'A CSP is formally represented as (X, D, C): variables, domains, and constraints.',
    ),
    Question(
      'In 9x9 Sudoku modeled as a binary CSP, which cells share an inequality constraint with R1C1?',
      [
        'Only R1C2 and R2C1',
        'Every other cell in row 1, column 1, and the top-left 3x3 box (20 neighbors)',
        'All 80 other cells on the board',
        'Only cells that already contain clues',
      ],
      1,
      'Each Sudoku cell has 8 row peers + 8 column peers + 4 remaining box peers = 20 distinct neighbors.',
    ),
    Question(
      'What does the Minimum Remaining Values (MRV) heuristic select next?',
      [
        'The variable with the largest domain',
        'The unassigned variable with the fewest legal values remaining',
        'The variable with the smallest index in the input list',
        'A random already-assigned variable',
      ],
      1,
      'MRV follows the fail-first principle to prune impossible branches as early as possible.',
    ),
    Question(
      'How does Forward Checking differ from plain Backtracking?',
      [
        'It skips constraint checks completely',
        'After assigning X_i, it immediately prunes inconsistent values from unassigned neighbors\' domains',
        'It solves the problem without ever backtracking',
        'It assigns all variables simultaneously',
      ],
      1,
      'Forward checking looks one step ahead to prune conflicting values from neighbors and detect empty domains early.',
    ),
    Question(
      'When is the degree heuristic used in variable ordering?',
      [
        'To replace all binary constraints',
        'As a tie-breaker among variables with equal MRV remaining values by picking the one with the most unassigned neighbors',
        'Only after the puzzle is solved',
        'To choose which value to assign first',
      ],
      1,
      'When multiple variables tie on MRV, choosing the one involved in the most constraints with unassigned peers reduces future branching.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'With Sudoku and Easy preset selected, keep Backtracking + MRV + Degree active and tap Step a few times, then Run.',
      'Cells highlight blue as variables are tried/assigned and solve cleanly with few or zero backtracks.',
    ),
    ProcedureStep(
      'Switch to Hard preset, uncheck Minimum remaining values (MRV) to use Input order, and tap Compare all solvers.',
      'The Observations table compares Backtracking, Forward checking, and AC-3 with MAC on the exact same puzzle, showing fewer assignments/backtracks as propagation strengthens.',
    ),
    ProcedureStep(
      'Tap Reset, re-enable MRV + Degree, and tap Propagate only (AC-3).',
      'AC-3 prunes unsupported candidates across rows, columns, and boxes and stops with Arc-consistent (or Unsatisfiable if a contradiction is found).',
    ),
    ProcedureStep(
      'Switch to Exam scheduling, inspect the Exam conflicts list, and step through Backtracking vs AC-3 with MAC.',
      'The timetable grid marks slots as Available, Assigned, or — as conflicts prune incompatible time slots.',
    ),
    ProcedureStep(
      'Open Edit custom puzzle, enter an invalid clue or conflicting exam pair, and tap Apply puzzle.',
      'Validation catches conflicting clues or malformed input and displays an Invalid notice without crashing.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'Why does Forward Checking immediately backtrack if any unassigned neighbor\'s domain becomes empty?',
      [
        'Because an empty domain means that neighbor has no legal values left under the current partial assignment',
        'Because the puzzle is guaranteed to be solved',
        'Because AC-3 only works on empty domains',
        'Because MRV requires empty domains',
      ],
      0,
      'If any variable has 0 remaining candidates, the current partial assignment cannot be extended to a valid solution.',
    ),
    Question(
      'In AC-3, what happens when revising arc (X_i, X_j) removes at least one value from D_i?',
      [
        'The algorithm terminates immediately',
        'Incoming arcs (X_k, X_i) for neighbors k != j are re-queued for revision',
        'Only (X_i, X_j) is checked again forever',
        'All previously assigned variables are cleared',
      ],
      1,
      'Shrinking D_i may remove the last support for values in neighbor domains D_k, so (X_k, X_i) must be revisited.',
    ),
    Question(
      'What does the "Arc-consistent" status after running "Propagate only (AC-3)" signify?',
      [
        'Every arc is consistent, though search may still be needed to find a complete assignment',
        'A complete solution has already been assigned to every variable',
        'The puzzle is guaranteed to have no solution',
        'All binary constraints were deleted',
      ],
      0,
      'Arc consistency prunes locally unsupported values, but multiple consistent values can remain per variable.',
    ),
    Question(
      'During backtracking, why must the solver maintain a trail of pruned (variable, value, index) entries?',
      [
        'To count how many Sudoku boxes exist',
        'To restore pruned candidates back into their domains when undoing a failed branch',
        'To convert binary constraints into unary ones',
        'To sort the Observations table alphabetically',
      ],
      1,
      'Pruning removes values from domains along a branch; restoring from the trail ensures later branches see the true available candidates.',
    ),
    Question(
      'On Hard Sudoku, how does AC-3 with MAC typically compare to plain Backtracking with the same variable ordering?',
      [
        'MAC performs far fewer assignment attempts and backtracks because transitive pruning eliminates dead ends early',
        'Plain Backtracking always prunes more domain values than MAC',
        'MAC cannot solve Sudoku puzzles',
        'Both visit the exact same number of assignments and backtracks',
      ],
      0,
      'MAC propagates constraints across the entire graph at each step, shrinking domains and preventing futile exploration.',
    ),
    Question(
      'In the Exam scheduling preset, if Algorithms is assigned Mon 09:00 and conflicts with Databases, what does Forward Checking remove from Databases?',
      [
        'Tue 09:00',
        'Mon 09:00',
        'All slots',
        'Nothing',
      ],
      1,
      'The binary inequality constraint forbids Databases from taking the same Mon 09:00 slot as Algorithms.',
    ),
    Question(
      'Suppose variable A has 2 legal values and 4 unassigned neighbors, while variable B has 2 legal values and 1 unassigned neighbor. Which variable does MRV + Degree pick?',
      [
        'Variable B',
        'Variable A',
        'Neither; it halts',
        'Both simultaneously',
      ],
      1,
      'MRV ties at 2 legal values, and the degree tie-breaker selects A because 4 > 1 unassigned neighbors.',
    ),
    Question(
      'What is the difference between an "attempt" event and a "conflict" event in plain Backtracking?',
      [
        'An attempt tries a value from the domain; a conflict triggers when that value violates a constraint with an already-assigned neighbor',
        'They are identical events',
        'Conflict only occurs in Exam scheduling',
        'Attempt only runs during standalone AC-3',
      ],
      0,
      'Backtracking checks assigned neighbors when trying each candidate and skips values that immediately conflict.',
    ),
    Question(
      'When can a CSP be declared Unsatisfiable before search even begins?',
      [
        'When initial unary pruning, forward checking from clues, or initial AC-3 empties any variable\'s domain',
        'Whenever MRV is unchecked',
        'Whenever playback speed is set to Slow',
        'Only after trying every possible assignment in Backtracking',
      ],
      0,
      'If propagation empties a variable\'s domain from the initial clues alone, no solution can exist.',
    ),
    Question(
      'What happens when you tap Cancel during an active search?',
      [
        'The solver halts, restores initial clues and domains from the trail, and sets status to Cancelled',
        'The puzzle is deleted permanently',
        'The solver switches to Maximum speed and finishes',
        'All clues are turned into blanks',
      ],
      0,
      'Cancelling cleanly unwinds the trail so the board returns to its initial clue state.',
    ),
  ],
  references: [
    Reference(
      'Artificial Intelligence: A Modern Approach (Ch. 6: Constraint Satisfaction Problems)',
      'Stuart Russell & Peter Norvig — Pearson (4th ed.)',
    ),
    Reference(
      'Consistency in Networks of Relations (AC-3 Algorithm)',
      'Alan K. Mackworth (1977) — Artificial Intelligence, 8(1), 99–118',
    ),
    Reference(
      'Constraint Processing',
      'Rina Dechter — Morgan Kaufmann',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: AI-2 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
