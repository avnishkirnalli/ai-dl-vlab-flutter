import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'sc_5_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Sc5Simulation();

/// SC-5 — Independent experiment unit.
const Experiment sc5Experiment = Experiment(
  id: 20,
  code: 'SC-5',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-5-kohonen-self-organizing-maps-and-competitive-learning',
  title: 'Kohonen Self-Organizing Maps and Competitive Learning',
  tagline: 'Topology-preserving winner-take-all maps',
  level: 'Intermediate',
  topic: 'Soft Computing',
  minutes: 25,
  icon: Icons.blur_circular_rounded,
  gradient: [Color(0xFFF4511E), Color(0xFFBF360C)],
  aim: 'Train Kohonen Self-Organizing Maps (SOM) using winner-take-all competition and neighborhood cooperation to project topology onto a 2D grid.',
  outcomes: [
    'Identify the Best Matching Unit (BMU) by Euclidean prototype distance',
    'Apply decaying neighborhood kernels to preserve input topology',
    'Measure map convergence via average quantization error',
  ],
  prerequisites: ['MA-1', 'SC-3'],
  unlocks: ['ML-10'],
  glossary: [
    GlossaryTerm('Best Matching Unit (BMU)', 'SOM lattice neuron whose weight vector is closest to the input sample.'),
    GlossaryTerm('Neighborhood Function', 'Gaussian kernel centered at the BMU pulling nearby grid prototypes toward the input.'),
    GlossaryTerm('Competitive Learning', 'Unsupervised scheme where output neurons compete to represent each pattern.'),
    GlossaryTerm('U-Matrix', 'Unified distance matrix visualizing inter-neuron distances to reveal cluster borders.'),
  ],
  theory: [
    TheorySection(
      'Competitive Learning & the Best Matching Unit',
      'A Kohonen Self-Organizing Map (SOM) is an unsupervised neural lattice that arranges prototypes w_{i,j} to mirror the distribution of input vectors x. On each step, all neurons compete and the Best Matching Unit (BMU) is the neuron with the smallest Euclidean distance ||x - w_{i,j}||.',
      equation: 'BMU = argmin_{i,j} ||x - w_{i,j}||_2',
      equationCaption: 'No class labels are required — only geometric proximity in input space.',
    ),
    TheorySection(
      'Topological Cooperation via Gaussian Neighborhood',
      'Instead of updating only the winner, a SOM also pulls neighboring lattice nodes toward x, weighted by a Gaussian kernel h(d) over grid distance d from the BMU. This cooperation keeps adjacent grid neurons mapped to adjacent regions of the data space.',
      equation: 'h_{b,k}(t) = exp(-d_{grid}(b, k)^2 / (2 * sigma(t)^2))\nw_k <- w_k + eta(t) * h_{b,k}(t) * (x - w_k)',
      equationCaption: 'Nodes far from the BMU in grid space receive negligible updates.',
    ),
    TheorySection(
      'Decaying Learning Rate & Radius',
      'Both learning rate eta(t) and neighborhood radius sigma(t) shrink linearly toward 0 across iterations. Early broad updates unfold the lattice globally; late small updates fine-tune individual prototypes onto cluster centers.',
      equation: 'eta(t) = eta0 * (1 - t / T),   sigma(t) = sigma0 * (1 - t / T)',
      equationCaption: 'Two-phase annealing prevents topological twists and oscillation.',
    ),
    TheorySection(
      'Quantization Error',
      'Average quantization error measures the mean Euclidean distance from every data point to its closest SOM prototype (BMU). Decreasing quantization error indicates the map represents the underlying clusters more accurately.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with the default 5×5 SOM grid and inspect the 9 data points forming 3 clusters.',
      'Observe the initial random lattice stretched unevenly across the unit square.',
    ),
    ProcedureStep(
      'Tap Step once and inspect the highlighted gold BMU and Current Step Details card.',
      'Verify the BMU is the closest neuron to the active input and moves toward it.',
    ),
    ProcedureStep(
      'Tap Train 10 repeatedly (or Auto-Train) until iteration approaches 100.',
      'Watch the lattice unfold and settle cleanly over all three clusters while Quantization Error drops.',
    ),
    ProcedureStep(
      'Compare a small neighborhood radius (σ₀ = 1.0) against a wide radius (σ₀ = 4.0).',
      'Wide initial radii produce smoother, less tangled topology preservation.',
    ),
    ProcedureStep(
      'Increase Grid Size to 8×8 and tap Reset to train a denser map.',
      'Observe finer cluster coverage at lower final quantization error.',
    ),
  ],
  preTest: [
    Question(
      'What type of learning paradigm is a Kohonen Self-Organizing Map (SOM)?',
      ['Supervised regression', 'Unsupervised competitive learning', 'Reinforcement learning', 'Linear programming'],
      1,
      'SOM learns prototypes purely from unlabeled input vectors.',
    ),
    Question(
      'What does BMU stand for in a SOM?',
      ['Basic Memory Unit', 'Best Matching Unit', 'Binary Matrix Update', 'Balanced Mean Utility'],
      1,
      'The BMU is the lattice neuron whose weight vector is closest to the input sample.',
    ),
    Question(
      'Which distance metric is commonly used to find the BMU?',
      ['Euclidean distance', 'Hamming parity', 'Cross entropy', 'Cosine inverse'],
      0,
      'SOM compares ||x - w_{i,j}||_2 across every neuron in the grid.',
    ),
    Question(
      'Why does a SOM update neighbors of the BMU as well as the winner itself?',
      ['To make weights random', 'To preserve topological relationships in the 2D grid', 'To ignore the learning rate', 'To force all nodes to overlap at (0, 0)'],
      1,
      'Neighborhood cooperation ensures adjacent grid nodes represent nearby input regions.',
    ),
    Question(
      'How do learning rate eta and neighborhood radius sigma change during SOM training?',
      ['Both increase linearly', 'Both decay gradually toward 0', 'Both stay infinite', 'Only sigma increases'],
      1,
      'Decaying both parameters allows global ordering first, then fine local tuning.',
    ),
  ],
  postTest: [
    Question(
      'What is the value of the Gaussian neighborhood kernel h(d) when a node IS the BMU (d = 0)?',
      ['0.0', '0.5', '1.0', 'depends on input'],
      2,
      'exp(0) = 1.0, so the BMU always receives the full learning-rate update.',
    ),
    Question(
      'If initial learning rate eta0 = 0.50 and iteration t = 60 out of T = 100, what is the current learning rate?',
      ['0.10', '0.20', '0.30', '0.50'],
      1,
      'eta(60) = 0.50 * (1 - 60/100) = 0.50 * 0.40 = 0.20.',
    ),
    Question(
      'What happens to the SOM weight update w_k <- w_k + eta * h * (x - w_k) geometrically?',
      ['Node w_k moves directly away from x', 'Node w_k moves a fraction (eta * h) of the way toward x', 'Node w_k jumps to the origin', 'Node w_k swaps with another node'],
      1,
      'Adding a positive fraction of (x - w_k) pulls w_k linearly toward the input x.',
    ),
    Question(
      'What does decreasing average quantization error indicate?',
      ['The map is diverging', 'Prototypes are fitting closer to the input data clusters', 'The grid size shrank', 'The learning rate increased'],
      1,
      'Lower average distance from each sample to its BMU means better representation.',
    ),
    Question(
      'In a 5×5 SOM grid, how many total competitive neurons exist?',
      ['5', '10', '20', '25'],
      3,
      'A 5×5 2D lattice contains 25 prototype neurons.',
    ),
    Question(
      'What distance is passed into the Gaussian neighborhood function h(d)?',
      ['Grid distance between node (i, j) and BMU (b_i, b_j)', 'Weight distance to origin', 'Iteration index', 'Class label difference'],
      0,
      'Neighborhood influence is computed over the 2D lattice coordinates, not input coordinates.',
    ),
    Question(
      'Why can setting the initial neighborhood radius sigma0 too small cause problems?',
      ['Nodes update individually, risking twisted/untangled topology', 'All nodes collapse to one point', 'Training stops immediately', 'Quantization error becomes negative'],
      0,
      'Without early broad cooperation, different parts of the grid cannot smoothly align.',
    ),
    Question(
      'Which classical clustering task is a SOM most closely related to when sigma -> 0?',
      ['Online k-means clustering', 'Logistic regression', 'Naive Bayes', 'ARIMA forecasting'],
      0,
      'When only the BMU updates, SOM reduces to winner-take-all competitive k-means.',
    ),
    Question(
      'What is a U-Matrix used for after training a SOM?',
      ['Computing matrix inverses', 'Visualizing distances between neighboring neurons to reveal cluster boundaries', 'Encoding labels', 'Tuning learning rate'],
      1,
      'Large inter-neuron distances in the U-Matrix highlight gaps separating clusters.',
    ),
    Question(
      'Which statement best describes topology preservation in a trained SOM?',
      ['Close points in input space tend to activate close neurons on the 2D lattice', 'Every input activates all neurons equally', 'Input order must be sorted', 'Labels determine grid position'],
      0,
      'SOM forms a continuous low-dimensional sheet mirroring input neighborhood structure.',
    ),
  ],
  references: [
    Reference(
      'Self-Organized Formation of Topologically Correct Feature Maps',
      'Teuvo Kohonen (1982) — Biological Cybernetics, 43, 59-69',
    ),
    Reference(
      'Self-Organizing Maps (3rd ed.)',
      'Teuvo Kohonen (2001) — Springer',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: SC-5 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
