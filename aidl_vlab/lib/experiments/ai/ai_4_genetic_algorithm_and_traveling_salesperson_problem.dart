import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_4_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai4Simulation();

/// AI-4 — Independent experiment unit.
const Experiment ai4Experiment = Experiment(
  id: 43,
  code: 'AI-4',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-4-genetic-algorithm-and-traveling-salesperson-problem',
  title: 'Genetic Algorithm and Traveling Salesperson Problem',
  tagline: 'Evolve tours via selection, crossover, and mutation',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.biotech_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'Evolve short closed Traveling Salesperson tours through seeded cities while comparing tournament vs roulette selection, order crossover, swap mutation, and elitism across reproducible runs.',
  outcomes: [
    'Encode valid TSP permutations and evaluate inverse tour-length fitness',
    'Apply order crossover (OX) without creating duplicate cities',
    'Balance selection pressure, mutation rate, and elitism against premature convergence',
  ],
  prerequisites: ['MA-5', 'ST-1', 'SC-6', 'AI-2'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Chromosome',
      'Encoded candidate solution (here a permutation of cities).',
    ),
    GlossaryTerm(
      'Order Crossover (OX)',
      'Permutation-safe recombination preserving a parent slice and relative city order.',
    ),
    GlossaryTerm(
      'Mutation',
      'Random local perturbation (e.g., 2-opt or swap) maintaining population diversity.',
    ),
    GlossaryTerm(
      'Elitism',
      'Copying top-fitness individuals unchanged into the next generation.',
    ),
  ],
  theory: [
    TheorySection(
      'TSP Permutation Encoding and Reciprocal Fitness',
      'In the Euclidean Traveling Salesperson Problem, N cities lie on a 2D plane and a candidate solution is a cyclic permutation pi = (c_1, c_2, ..., c_N) visiting each city once before returning to c_1. Tour cost is the closed Euclidean sum L(pi), and Genetic Algorithm fitness is defined as f(pi) = 1 / L(pi) so shorter tours receive higher fitness.',
      equation: 'L(pi) = sum_{i=1}^N ||x_{pi(i)} - x_{pi((i mod N)+1)}||_2,   f(pi) = 1 / L(pi)',
      equationCaption:
          'Permutations prevent revisiting or skipping cities while keeping closed-route symmetry.',
    ),
    TheorySection(
      'Tournament and Roulette Wheel Selection',
      'Selection biases reproduction toward fitter tours while keeping some diversity. k-Tournament selection draws k individuals at random and picks the best-ranked tour; increasing k raises selection pressure. Roulette wheel selection samples parents with probability proportional to normalized fitness w_i / sum_j w_j (scaled by max fitness for numerical stability).',
      equation: 'P(i) = (f_i / f_max) / sum_j (f_j / f_max)',
      equationCaption:
          'Higher selection pressure speeds early improvement but increases premature convergence risk.',
    ),
    TheorySection(
      'Order Crossover (OX) and Swap Mutation',
      'Standard single-point crossover creates invalid TSP tours with repeated or missing cities. Order Crossover (OX) copies a contiguous slice [low..high] from Parent 1, then fills the remaining positions cyclically starting after high using unused cities in the exact order they appear in Parent 2. Swap mutation exchanges two distinct positions in an offspring with probability p_m to reintroduce lost edges.',
      equation: 'OX: copy P1[low..high], fill remaining cyclically from P2',
      equationCaption:
          'Crossover is sampled per parent pair (p_c); swap mutation is sampled per offspring (p_m).',
    ),
    TheorySection(
      'Elitism and Reproducible Multi-Seed Evaluation',
      'Copying the top E individuals unchanged into the next generation guarantees the best-so-far tour length never worsens across generations. Because Genetic Algorithms are stochastic, comparing parameter settings fairly requires running both baseline and contender across the exact same set of evolution seeds on the same city coordinates.',
      equation: 'L_best^(t+1) <= L_best^(t)   whenever E >= 1',
      equationCaption:
          'Mulberry32 seeded PRNG ensures identical city layouts and reproducible experiments.',
    ),
  ],
  preTest: [
    Question(
      'How is a candidate TSP tour encoded as a chromosome in this Genetic Algorithm?',
      [
        'A permutation of all N city indices visited once in a closed loop',
        'A binary bitstring of arbitrary length',
        'A single scalar coordinate',
        'A list allowing repeated cities and skipped nodes',
      ],
      0,
      'Each chromosome is a valid permutation of 0..N-1 representing the cyclic visiting order.',
    ),
    Question(
      'Why is tour fitness computed as f = 1 / L(tour) instead of L(tour)?',
      [
        'Because TSP minimizes tour length L, so shorter tours must have larger fitness values',
        'Because tour length is always negative',
        'To make all tours have identical fitness',
        'Because Euclidean distance cannot be summed',
      ],
      0,
      'Selection operators favor higher fitness, so taking the reciprocal turns length minimization into fitness maximization.',
    ),
    Question(
      'Why cannot naive one-point binary crossover be applied directly to TSP permutations?',
      [
        'It can duplicate some cities and omit others, producing invalid tours',
        'It always produces the optimal tour in generation 1',
        'It reverses the Euclidean distance matrix',
        'It requires continuous floating-point genes',
      ],
      0,
      'Splicing prefixes and suffixes of two permutations generally breaks the one-visit-per-city constraint.',
    ),
    Question(
      'What is the main role of elitism (E >= 1) in an evolutionary run?',
      [
        'To preserve the top E individuals unchanged so best-so-far quality never regresses',
        'To double the city count every generation',
        'To replace all offspring with random tours',
        'To disable mutation completely',
      ],
      0,
      'Carrying the best E individuals forward protects good tours from destructive crossover or mutation.',
    ),
    Question(
      'Why does the simulator use separate City seed and Evolution seed inputs?',
      [
        'To hold the city map fixed while testing multiple stochastic GA runs across different evolution seeds',
        'Because city coordinates change during crossover',
        'To prevent roulette selection from running',
        'To force population size to equal city count',
      ],
      0,
      'Separating map generation from search randomness enables fair multi-seed parameter comparisons on the same problem.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with the default 20 cities (seed 42) and Tournament (3) settings, tap Next generation a few times, then tap Run.',
      'The closed maroon tour untangles crossings over generations while Best fitness rises above Population average in the Fitness history plot.',
    ),
    ProcedureStep(
      'Tap Save baseline, change Selection to Roulette wheel (or raise Mutation prob. to 0.35), and tap Compare settings with seeds 42, 43, 44.',
      'The paired comparison table runs both configurations on identical city coordinates and evolution seeds and reports per-seed and mean best tour lengths.',
    ),
    ProcedureStep(
      'Reset to defaults, set Elite count to 0 and Mutation prob. to 0.00, and run 200 generations.',
      'Without elitism or mutation, population diversity collapses early and best tour quality stalls or fluctuates.',
    ),
    ProcedureStep(
      'Increase Tournament size toward Population size, or compare Tournament 2 vs Tournament 10 using Compare settings.',
      'Stronger tournament pressure converges faster initially, while gentler selection can avoid premature stagnation on harder maps.',
    ),
    ProcedureStep(
      'Tap Record observation after runs with different City counts, seeds, or operators, then inspect the Observations table.',
      'Each entry logs Cities / seed, Evolution seed, Generation, Best length, Improvement %, and the full settings summary.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'Given Parent 1 = [0, 1, 2, 3, 4] and Parent 2 = [0, 4, 1, 2, 3] with Order Crossover slice [1..3] (indices 1 to 3), what is the resulting child?',
      [
        '[0, 1, 2, 3, 4]',
        '[4, 1, 2, 3, 0]',
        '[3, 1, 2, 3, 4]',
        '[1, 2, 3, 4, 0]',
      ],
      1,
      'Slice [1..3] copies [1, 2, 3] into indices 1..3; scanning Parent 2 from index 4 visits [3 (used), 0 -> index 4, 4 -> index 0], giving [4, 1, 2, 3, 0].',
    ),
    Question(
      'What does Swap mutation do to a candidate tour [0, 1, 2, 3, 4] when indices 1 and 4 are chosen?',
      [
        'Produces [0, 4, 2, 3, 1]',
        'Deletes cities 1 and 4',
        'Sorts the entire tour numerically',
        'Copies Parent 2 into indices 1..4',
      ],
      0,
      'Swap mutation exchanges the elements at the two randomly chosen distinct indices, preserving a valid permutation.',
    ),
    Question(
      'How does increasing Tournament size k from 2 to 20 affect the Genetic Algorithm?',
      [
        'Increases selection pressure toward top individuals, risking premature convergence to a local optimum',
        'Makes selection completely uniform random',
        'Guarantees finding the exact global optimum in 1 generation',
        'Disables crossover',
      ],
      0,
      'Large tournaments strongly favor only the highest-ranked tours, shrinking diversity rapidly.',
    ),
    Question(
      'In roulette wheel selection, why are fitness values divided by f_max before computing selection weights?',
      [
        'Normalizing by f_max keeps weights in (0, 1] and prevents floating-point overflow or underflow',
        'To turn maximization into minimization',
        'To make all individuals have zero probability',
        'To remove the elite individuals',
      ],
      0,
      'Scaling by the maximum fitness preserves exact relative ratios while keeping sums numerically well-behaved.',
    ),
    Question(
      'Suppose Generation 0 has Best length 800.000 and Generation 200 reaches Best length 400.000. What Improvement % is displayed?',
      ['50.00%', '100.00%', '200.00%', '40.00%'],
      0,
      'Improvement = 100 * (1 - 400 / 800) = 50.00%.',
    ),
    Question(
      'Why does the Best line stay monotonically non-decreasing in Fitness history when Elite count >= 1?',
      [
        'The best tour from the current population is copied directly into the next generation without alteration',
        'Mutation can only shorten tours',
        'Crossover always halves tour length',
        'The fitness chart ignores generation 0',
      ],
      0,
      'Because at least one copy of the fittest individual survives intact, generation best fitness cannot drop.',
    ),
    Question(
      'What happens if Crossover probability is set to 0.0 and Mutation probability to 0.0 with Elites = 2?',
      [
        'Offspring are exact copies of selected parents, so no new permutations are ever created beyond initial diversity',
        'The algorithm switches to AC-3',
        'Tour length reaches 0',
        'City coordinates are regenerated each generation',
      ],
      0,
      'Without crossover or mutation, selection alone can only replicate permutations present in generation 0.',
    ),
    Question(
      'Why does Compare settings evaluate baseline and contender on a list of multiple seeds (e.g., 42, 43, 44)?',
      [
        'Single-seed runs can be lucky or unlucky; paired multi-seed evaluation compares average performance fairly',
        'Each seed generates a completely different set of cities',
        'Because Tournament selection requires 3 seeds',
        'To run only generation 0',
      ],
      0,
      'Averaging across multiple evolution seeds on the same city layout isolates genuine algorithm differences from random luck.',
    ),
    Question(
      'What validation error triggers if Elite count is set equal to Population size?',
      [
        'Elites must be an integer from 0 to Population - 1, because at least one offspring slot must remain',
        'Crossover becomes 1.0 automatically',
        'City count resets to 3',
        'Nothing; all elites are mutated',
      ],
      0,
      'If elites == population, zero offspring can be produced in each generation.',
    ),
    Question(
      'When looking at the Best tour map, what does an uncrossed closed polygon generally indicate compared to generation 0?',
      [
        'Eliminating crossing edges shortens Euclidean paths via the triangle inequality',
        'The tour skipped half the cities',
        'All cities were moved to the corners',
        'Fitness dropped to zero',
      ],
      0,
      'In Euclidean geometry, replacing two intersecting edges with non-intersecting ones strictly reduces total path length.',
    ),
  ],
  references: [
    Reference(
      'Adaptation in Natural and Artificial Systems',
      'John H. Holland (1975) — University of Michigan Press',
    ),
    Reference(
      'Applying Adaptive Algorithms to Epistatic Domains (Order Crossover OX)',
      'Lawrence Davis (1985) — IJCAI, pp. 162–164',
    ),
    Reference(
      'Genetic Algorithms in Search, Optimization, and Machine Learning',
      'David E. Goldberg (1989) — Addison-Wesley',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: AI-4 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
