import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'sc_6_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Sc6Simulation();

/// SC-6 — Independent experiment unit.
/// Aligned to website `sc6` (Discrete Hopfield Network & BAM) as source of truth.
const Experiment sc6Experiment = Experiment(
  id: 21,
  code: 'SC-6',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-6-swarm-intelligence-and-neuro-fuzzy-hybrid-systems',
  title: 'Hopfield Network and Bidirectional Associative Memory',
  tagline: 'Content-addressable recall via DHN and BAM',
  level: 'Advanced',
  topic: 'Soft Computing',
  minutes: 25,
  icon: Icons.grain_rounded,
  gradient: [Color(0xFFE65100), Color(0xFFBF360C)],
  aim: 'Store bipolar patterns using Hebbian outer-product weights and recall clean memories from noisy inputs using Discrete Hopfield Networks (DHN) and Bidirectional Associative Memory (BAM).',
  outcomes: [
    'Construct a symmetric, zero-diagonal Hebbian weight matrix W for bipolar patterns',
    'Trace iterative Hopfield recall and Lyapunov energy minimization',
    'Contrast auto-associative DHN recall with hetero-associative BAM recall',
  ],
  prerequisites: ['MA-5', 'SC-4'],
  unlocks: ['AI-3', 'AI-4'],
  glossary: [
    GlossaryTerm('Hopfield Network (DHN)', 'Recurrent symmetric network acting as content-addressable associative memory.'),
    GlossaryTerm('BAM', 'Two-layer Bidirectional Associative Memory linking paired bipolar vectors.'),
    GlossaryTerm('Hebbian Storage', 'Outer-product sum W_ij = sum(p_i * p_j) with zero diagonal (W_ii = 0).'),
    GlossaryTerm('Energy Function', 'Lyapunov scalar E = -0.5 * s^T W s whose local minima act as stored attractors.'),
  ],
  theory: [
    TheorySection(
      'Hebbian Storage & Symmetric Weights',
      'A Discrete Hopfield Network stores bipolar patterns p^(m) in {-1, +1}^n by summing their outer products and setting diagonal entries to zero (no self-connections). This yields a symmetric weight matrix W.',
      equation: 'W_ij = sum_m p_i^(m) * p_j^(m)   for i != j,   W_ii = 0',
      equationCaption: 'Symmetry (W_ij = W_ji) and zero diagonal ensure stable attractor dynamics.',
    ),
    TheorySection(
      'Iterative Hopfield Recall',
      'Starting from a corrupted or noisy cue s(0), each neuron updates its state based on the sign of its weighted input sum. Clean stored memories act as stable fixed points (attractors).',
      equation: 's_i(t+1) = +1  if sum_j W_ij * s_j(t) >= 0,   else -1',
      equationCaption: 'Synchronous recall runs until the state stops changing or hits max iterations.',
    ),
    TheorySection(
      'Lyapunov Energy Landscape',
      'Hopfield defined a scalar energy function E(s) that decreases monotonically along asynchronous updates. Stored patterns sit in energy valleys, pulling nearby noisy patterns downhill during recall.',
      equation: 'E(s) = -0.5 * sum_i sum_j W_ij * s_i * s_j',
      equationCaption: 'Lower energy indicates closer alignment with a stored attractor.',
    ),
    TheorySection(
      'Bidirectional Associative Memory (BAM)',
      'Whereas DHN is auto-associative (recalling a pattern from a noisy version of itself), BAM connects two layers (X and Y) bidirectionally to recall the closest matching stored association based on bipolar dot-product overlap.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Keep DHN (Hopfield) selected with default Pattern 1 (+1 −1 +1 −1), Pattern 2 (−1 +1 −1 +1), and Noisy Input (+1 −1 +1 +1).',
      'Inspect the symmetric zero-diagonal Hebbian Weight Matrix (W).',
    ),
    ProcedureStep(
      'Tap Train & Recall and check Iterations, Recalled Match, and Energy (E).',
      'The single flipped bit corrects back to Pattern 1 and Energy drops into the attractor valley.',
    ),
    ProcedureStep(
      'Flip bits in Noisy Input to move closer to Pattern 2 and tap Step repeatedly.',
      'Observe the recurrent diagram colors flipping to Pattern 2 as energy decreases.',
    ),
    ProcedureStep(
      'Try setting Noisy Input halfway between Pattern 1 and Pattern 2 (2 bits matching each).',
      'Note how ties or orthogonal cues can settle on unexpected or spurious states.',
    ),
    ProcedureStep(
      'Switch to BAM (Associative) and tap Train & Recall.',
      'Compare the two-layer bipartite X -> Y diagram against the single-layer recurrent DHN ring.',
    ),
  ],
  preTest: [
    Question(
      'What values do bipolar pattern vectors take in a standard Hopfield network?',
      ['{0, 1}', '{-1, +1}', '[0, 1]', 'Any integer'],
      1,
      'Bipolar encoding uses -1 and +1 so dot products measure exact agreement minus disagreement.',
    ),
    Question(
      'What are the diagonal entries W_ii of a Discrete Hopfield weight matrix?',
      ['All +1', 'All -1', 'All 0 (no self-connections)', 'Random values'],
      2,
      'Setting W_ii = 0 removes self-feedback and helps guarantee Lyapunov energy stability.',
    ),
    Question(
      'What is the symmetry property of the Hopfield weight matrix W?',
      ['W_ij = -W_ji', 'W_ij = W_ji', 'W is strictly upper triangular', 'W is diagonal'],
      1,
      'Outer products of vectors are symmetric: p_i*p_j = p_j*p_i.',
    ),
    Question(
      'What is the key difference between auto-associative (DHN) and hetero-associative (BAM) memory?',
      ['BAM connects two paired pattern layers; DHN recalls a pattern from a noisy copy of itself', 'DHN has no weights', 'BAM only uses 1 neuron', 'DHN is supervised regression'],
      0,
      'DHN maps patterns back to themselves; BAM maps paired vectors across X and Y layers.',
    ),
    Question(
      'In a Hopfield energy landscape, what do stored patterns correspond to?',
      ['Global maxima', 'Local energy minima (attractors)', 'Saddle points only', 'Undefined discontinuities'],
      1,
      'Noisy states roll downhill in energy toward stored attractor valleys.',
    ),
  ],
  postTest: [
    Question(
      'For a single stored pattern p = [+1, -1, +1, -1], what is W_{1,2}?',
      ['-1', '0', '+1', '+2'],
      0,
      'W_{1,2} = p_1 * p_2 = (+1) * (-1) = -1.',
    ),
    Question(
      'For p1 = [+1, -1, +1, -1] and p2 = [-1, +1, -1, +1], what is W_{1,3}?',
      ['-2', '0', '+1', '+2'],
      3,
      'W_{1,3} = (+1)(+1) + (-1)(-1) = 1 + 1 = +2.',
    ),
    Question(
      'What happens to the energy E = -0.5 * s^T W s when a noisy bit is corrected toward a stored pattern?',
      ['Energy increases', 'Energy decreases (becomes more negative)', 'Energy stays infinite', 'Energy becomes undefined'],
      1,
      'Moving closer to an attractor valley strictly lowers Hopfield energy.',
    ),
    Question(
      'What is the approximate storage capacity of a standard n-neuron Hopfield network with random patterns?',
      ['~0.14 * n patterns', '2^n patterns', 'n^2 patterns', 'Always 1 pattern'],
      0,
      'Classic capacity is roughly 0.138 * n before spurious states cause heavy interference.',
    ),
    Question(
      'What is a "spurious state" in a Hopfield network?',
      ['A deleted neuron', 'An unintended stable attractor that was not explicitly stored', 'The learning rate', 'A zero weight'],
      1,
      'Linear combinations or inverted copies of stored patterns can create extra local minima.',
    ),
    Question(
      'If Pattern 1 = [+1, -1, +1, -1] and Test = [+1, -1, +1, +1], what is their bipolar dot product?',
      ['0', '+2', '+4', '-2'],
      1,
      '1 + 1 + 1 + (-1) = +2 (3 matches minus 1 mismatch).',
    ),
    Question(
      'Why does the sign activation s_i = +1 if sum >= 0 else -1 preserve bipolar states?',
      ['It maps any real weighted sum cleanly back to {-1, +1}', 'It outputs probabilities', 'It computes derivatives', 'It zeroes out weights'],
      0,
      'Thresholding at 0 returns discrete bipolar values matching the stored patterns.',
    ),
    Question(
      'If you store pattern p in a Hebbian Hopfield network, what is also automatically a stable attractor?',
      ['All zeros', 'Its exact negation -p', 'A random vector', 'Only the first bit'],
      1,
      'Since (-p_i)(-p_j) = p_i*p_j, the energy function is identical for p and -p.',
    ),
    Question(
      'How many distinct off-diagonal undirected weights exist in a 4-neuron symmetric Hopfield network?',
      ['4', '6', '12', '16'],
      1,
      'n*(n - 1)/2 = 4*3/2 = 6 unique symmetric pairs.',
    ),
    Question(
      'Why is BAM described as "bidirectional"?',
      ['Signals can recall Y from X and X from Y across the same weight matrix', 'Weights are all negative', 'It runs only once', 'It ignores input patterns'],
      0,
      'Both forward (W) and transpose (W^T) passes link the paired layers symmetrically.',
    ),
  ],
  references: [
    Reference(
      'Neural Networks and Physical Systems with Emergent Collective Computational Abilities',
      'John J. Hopfield (1982) — PNAS, 79(8), 2554-2558',
    ),
    Reference(
      'Bidirectional Associative Memories',
      'Bart Kosko (1988) — IEEE Trans. Systems, Man, and Cybernetics, 18(1), 49-60',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: SC-6 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
