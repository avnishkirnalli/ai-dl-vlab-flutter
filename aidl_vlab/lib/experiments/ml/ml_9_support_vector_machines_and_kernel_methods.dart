import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_9_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml9Simulation();

/// ML-9 — Support Vector Machine.
const Experiment ml9Experiment = Experiment(
  id: 30,
  code: 'ML-9',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-9-support-vector-machine',
  title: 'Support Vector Machine',
  tagline: 'Explore maximum margins and nonlinear kernels',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.align_horizontal_center_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFFA24D64)],
  aim: 'Fit a soft-margin SVM to generated data, visualize its maximum-margin boundary, and compare linear, polynomial, and RBF kernels as model settings or training samples change.',
  outcomes: [
    'Identify support vectors and interpret the decision boundary and ±1 margins',
    'Control the penalty for classification violations with C',
    'Compare linear, polynomial, and RBF kernels on separable, overlapping, and circular data',
  ],
  prerequisites: ['ML-8'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Support Vector',
      'Training point closest to the hyperplane that uniquely determines the margin.',
    ),
    GlossaryTerm(
      'Margin',
      'Width 2/||w|| separating positive and negative canonical hyperplanes.',
    ),
    GlossaryTerm(
      'Hinge Loss',
      'max(0, 1 - y_i*(w^T x_i + b)) penalizing margin violations.',
    ),
    GlossaryTerm(
      'RBF Kernel',
      'Radial Basis Function exp(-gamma*||x-x\'||^2) implicitly mapping to infinite dimensions.',
    ),
  ],
  theory: [
    TheorySection(
      'Maximum-Margin Classifier',
      'A support vector machine separates classes with a decision function whose zero contour is the boundary. The canonical margin boundaries occur at decision values −1 and +1; points on or inside these margins have nonzero Lagrange multipliers and influence the fitted separator.',
      equation: 'f(x) = Σᵢ αᵢyᵢK(xᵢ,x) + b',
      equationCaption: 'The sign of f(x) predicts the binary class.',
    ),
    TheorySection(
      'Soft Margin and C',
      'The soft-margin SVM allows violations when the classes are not perfectly separable. The penalty C controls the cost of those violations: larger C emphasizes fitting training examples, while smaller C permits a wider margin and more violations.',
      equation: 'min ½||w||² + CΣᵢ ξᵢ,   yᵢ(wᵀxᵢ+b) ≥ 1−ξᵢ',
      equationCaption: 'ξᵢ are nonnegative margin-violation variables.',
    ),
    TheorySection(
      'Kernel Functions',
      'A kernel computes an inner product in a transformed feature space without explicitly constructing that space. The linear kernel uses the input dot product; the degree-two polynomial kernel applies (γxᵀz+1)²; the RBF kernel responds to squared Euclidean distance and can form curved boundaries.',
      equation: 'Klinear(x,z)=xᵀz;   Kpoly(x,z)=(γxᵀz+1)²;   KRBF(x,z)=e^(−γ||x−z||²)',
      equationCaption:
          'Gamma controls the scale of polynomial and RBF kernel responses.',
    ),
    TheorySection(
      'Sequential Minimal Optimization',
      'The simulation uses a simplified sequential minimal optimization procedure. It selects a pair of Lagrange multipliers, computes feasible bounds that preserve the equality constraint, updates the pair, and adjusts the bias. Repeated sweeps continue until several consecutive passes make no changes or the sweep limit is reached.',
      equation: '0 ≤ αᵢ ≤ C,   Σᵢ αᵢyᵢ = 0',
      equationCaption: 'Support vectors are training samples with α greater than a small tolerance.',
    ),
  ],
  preTest: [
    Question(
      'What is a support vector?',
      [
        'A training point with a nonzero multiplier that influences the boundary',
        'A randomly chosen test point',
        'The center of every class',
        'A kernel parameter',
      ],
      0,
      'Support vectors lie on or inside the margin and determine the fitted separator.',
    ),
    Question(
      'What does the zero contour of the SVM decision function represent?',
      [
        'The decision boundary between the two predicted classes',
        'The +1 margin only',
        'The average training accuracy',
        'The dataset split',
      ],
      0,
      'The model predicts by the sign of its decision value, so zero is the class boundary.',
    ),
    Question(
      'What does a larger C generally encourage?',
      [
        'A stronger penalty for training classification violations',
        'Fewer support vectors in every case',
        'A wider margin regardless of data',
        'A smaller gamma',
      ],
      0,
      'A larger C gives violations a greater cost and emphasizes fitting training data.',
    ),
    Question(
      'Which kernel can model curved boundaries without explicit feature expansion?',
      ['RBF', 'Linear', 'Identity', 'Mean'],
      0,
      'The RBF kernel represents nonlinear similarities based on squared distance.',
    ),
    Question(
      'What is the role of gamma in the RBF kernel?',
      [
        'Controls how quickly similarity decreases with distance',
        'Sets the number of training samples',
        'Sets the number of classes',
        'Changes the C penalty directly',
      ],
      0,
      'Gamma sets the scale of the distance response in the RBF kernel.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Inspect the default separable dataset with a linear kernel and locate the boundary, margins, and support vectors.',
      'The plot distinguishes filled training points from white-filled held-out examples.',
    ),
    ProcedureStep(
      'Switch among linear, polynomial, and RBF kernels while comparing held-out accuracy and contours.',
      'Nonlinear kernels can form curved separators that a linear kernel cannot represent.',
    ),
    ProcedureStep(
      'Change C and gamma, then observe their effect on the support vectors and margin shape.',
      'C changes the violation penalty; gamma changes polynomial/RBF response scale.',
    ),
    ProcedureStep(
      'Try overlapping classes and concentric circles to examine different boundary challenges.',
      'The dataset selector regenerates a deterministic sample set for each data shape.',
    ),
    ProcedureStep(
      'Drag a training point and observe how the model is refitted from the changed sample location.',
      'The training split and support vectors are recomputed after each point movement.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How does the SVM predict a binary label from its decision function?',
      [
        'Use whether the decision value is nonnegative',
        'Use whether the kernel value is exactly one',
        'Use the nearest support-vector ID',
        'Use the sign of gamma',
      ],
      0,
      'A nonnegative decision value predicts class 1; a negative value predicts class 0.',
    ),
    Question(
      'What are the canonical margin levels shown in the contour plot?',
      ['−1 and +1', '−2 and +2', '0 only', '0.5 and 1'],
      0,
      'The two margin contours are decision values −1 and +1 around the zero boundary.',
    ),
    Question(
      'What happens to the soft-margin objective when C increases?',
      [
        'Margin violations receive a larger penalty',
        'The kernel is automatically changed to RBF',
        'The feature values are standardized',
        'The test set becomes part of training',
      ],
      0,
      'C scales the cost of slack variables representing margin violations.',
    ),
    Question(
      'Which kernel computes a dot product in the original input space?',
      ['Linear', 'Polynomial', 'RBF', 'All kernels use the same formula'],
      0,
      'The linear kernel is xᵀz.',
    ),
    Question(
      'What formula describes the degree-two polynomial kernel in this lab?',
      ['(γxᵀz + 1)²', 'e^(−γ||x−z||²)', 'xᵀz only', '||x−z||'],
      0,
      'The polynomial kernel applies a degree-two transform to the scaled dot product plus one.',
    ),
    Question(
      'What similarity does the RBF kernel use?',
      [
        'An exponential decay of squared Euclidean distance',
        'A linear function of the class label',
        'The sample index difference',
        'The sum of feature medians',
      ],
      0,
      'RBF similarity is exp(−γ||x−z||²).',
    ),
    Question(
      'What makes a training point a support vector in this simulation?',
      [
        'Its learned alpha exceeds a small positive tolerance',
        'It is included in the test split',
        'It has the largest feature coordinate',
        'It is nearest to the global mean',
      ],
      0,
      'The visualization marks training points whose learned multiplier is greater than 1e-4.',
    ),
    Question(
      'What constraint do paired multiplier updates preserve?',
      [
        'The label-weighted alpha sum remains zero',
        'Every alpha is exactly one',
        'Every class has the same number of support vectors',
        'Training accuracy remains fixed',
      ],
      0,
      'The dual equality constraint is Σᵢ αᵢyᵢ=0.',
    ),
    Question(
      'Why might a linear kernel underfit concentric circles?',
      [
        'A single straight boundary cannot separate the inner and outer rings',
        'The dataset contains no features',
        'The optimizer cannot calculate a dot product',
        'The margin always has zero width',
      ],
      0,
      'Circular classes require a nonlinear boundary, which the linear kernel cannot form.',
    ),
    Question(
      'What happens when a training point is dragged in the simulation?',
      [
        'The dataset is updated and the SVM is retrained',
        'Only the point color changes',
        'The point is moved into the test set',
        'The model parameters stay frozen',
      ],
      0,
      'Moving a training point triggers a new fit, split, and boundary calculation.',
    ),
  ],
  references: [
    Reference(
      'A Training Algorithm for Optimal Margin Classifiers',
      'Corinna Cortes and Vladimir Vapnik (1995), Proceedings of the 5th Annual Workshop on Computational Learning Theory, 144–152.',
    ),
    Reference(
      'The Nature of Statistical Learning Theory',
      'Vladimir N. Vapnik (1995), Springer.',
    ),
    Reference(
      'A Tutorial on Support Vector Machines for Pattern Recognition',
      'Christopher J. C. Burges (1998), Data Mining and Knowledge Discovery, 2, 121–167.',
    ),
  ],
);
