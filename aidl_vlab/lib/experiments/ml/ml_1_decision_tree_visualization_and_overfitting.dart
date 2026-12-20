import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_1_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml1Simulation();

/// ML-1 — Decision Tree Visualization and Overfitting.
const Experiment ml1Experiment = Experiment(
  id: 22,
  code: 'ML-1',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-1-decision-tree-visualization-and-overfitting',
  title: 'Decision Tree Visualization and Overfitting',
  tagline: 'Split impurity and prune over-deep trees',
  level: 'Beginner',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.park_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Visualize recursive Gini/Entropy splits in Decision Trees and see how unpruned depth overfits noise.',
  outcomes: [
    'Compute Gini impurity and Information Gain for candidate splits',
    'Recognize axis-aligned rectangular decision regions',
    'Prevent overfitting using max-depth limits and cost-complexity pruning',
  ],
  prerequisites: ['ST-2'],
  unlocks: ['ML-2', 'ML-6'],
  glossary: [
    GlossaryTerm(
      'Gini Impurity',
      '1 - sum(p_k^2); equals 0 for a pure leaf node.',
    ),
    GlossaryTerm(
      'Information Gain',
      'Entropy reduction achieved by partitioning data on a feature threshold.',
    ),
    GlossaryTerm(
      'Cost-Complexity Pruning',
      'Removing weak branches penalized by alpha * |leaves| to improve generalization.',
    ),
    GlossaryTerm(
      'Leaf Node',
      'Terminal decision-tree node outputting a class vote or mean value.',
    ),
  ],
  theory: [
    TheorySection(
      'Classification Trees and Gini Impurity',
      'A classification tree recursively partitions the feature space into regions. Each leaf predicts the majority class among its training samples. Gini impurity measures how often a randomly selected sample would be mislabeled if it were assigned according to the node class proportions; a pure node has impurity zero.',
      equation: 'Gini(S) = 1 - Σₖ pₖ²',
      equationCaption: 'pₖ is the fraction of samples in class k at the node.',
    ),
    TheorySection(
      'Entropy and Information Gain',
      'Entropy is another measure of class mixture. A candidate split is useful when its weighted child impurity is lower than the parent impurity. Information gain is the reduction, and the tree greedily selects the feature threshold with the greatest positive gain.',
      equation: 'H(S) = -Σₖ pₖ log₂(pₖ),   Gain = H(parent) - Σⱼ wⱼH(childⱼ)',
      equationCaption:
          'The same gain calculation can use Gini impurity instead.',
    ),
    TheorySection(
      'Choosing a Feature Threshold',
      'For each numeric feature, the learner sorts the training samples and considers midpoints between distinct adjacent values. Samples at or below the threshold go left; the rest go right. The weighted average impurity of both children is compared with the parent impurity, subject to the minimum leaf-size constraint.',
      equation: 't = (xᵢ + xᵢ₊₁) / 2,   Gₛₚₗᵢₜ = (nL·G(L) + nR·G(R)) / n',
      equationCaption:
          'Each split is axis-aligned and produces rectangular regions.',
    ),
    TheorySection(
      'Tree Complexity and Generalization',
      'Increasing maximum depth lets a tree make more detailed partitions and usually fit its training set more closely. A deep tree can also model noise, so its score on held-out examples may stop improving or decline. A larger minimum leaf size constrains complexity; compare both scores rather than selecting a model from training accuracy alone.',
      equation: 'Accuracy = correctly classified samples / total samples',
      equationCaption:
          'The held-out test set is not used to fit the displayed tree.',
    ),
  ],
  preTest: [
    Question(
      'What is the Gini impurity of a node containing only one class?',
      ['0', '0.5', '1', 'It depends on the feature scale'],
      0,
      'A pure node has p = 1 for one class, so 1 - Σpₖ² = 1 - 1² = 0.',
    ),
    Question(
      'For a node with two equally represented classes, what is its binary Gini impurity?',
      ['0', '0.25', '0.5', '1'],
      2,
      'With p₀ = p₁ = 0.5, Gini = 1 - (0.5² + 0.5²) = 0.5.',
    ),
    Question(
      'What does information gain measure for a proposed split?',
      [
        'The reduction in impurity from parent to weighted children',
        'The number of features in the dataset',
        'The fraction of test examples used in training',
        'The distance between the two class means',
      ],
      0,
      'Gain is parent impurity minus the weighted impurity of the child nodes.',
    ),
    Question(
      'Which samples should be used to calculate the final test accuracy?',
      [
        'Held-out samples that were not used to fit the tree',
        'Only the samples in the largest leaf',
        'The training samples, counted twice',
        'No samples; test accuracy is always 100%',
      ],
      0,
      'A separate held-out set estimates performance on unseen data.',
    ),
    Question(
      'What does the maximum-depth setting constrain?',
      [
        'How many split levels the tree can grow',
        'The number of classes in the dataset',
        'The range of the x feature',
        'The percentage of samples assigned to the test set',
      ],
      0,
      'The depth limit stops additional recursive splits beyond that level.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with maximum depth 4, minimum leaf size 3, Gini impurity, and noise 0.20.',
      'The reproducible two-moons dataset contains 160 samples, split into 120 training and 40 held-out test samples.',
    ),
    ProcedureStep(
      'Inspect the decision boundary and the trained decision tree.',
      'The tinted regions show the class predicted by each leaf; the plotted circles show both classes and which points are held out.',
    ),
    ProcedureStep(
      'Increase maximum tree depth and compare the training and test accuracy cards and depth chart.',
      'Training accuracy can keep increasing while held-out accuracy levels off or falls, indicating possible overfitting.',
    ),
    ProcedureStep(
      'Increase minimum samples per leaf, then switch between Gini impurity and Entropy.',
      'Larger leaves constrain the number of fine-grained regions; the criterion can select different impurity-reducing thresholds.',
    ),
    ProcedureStep(
      'Increase dataset noise and observe the refreshed decision boundary and accuracy chart.',
      'The two classes overlap more, making the classification task harder even when the tree settings are unchanged.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For class proportions p₀ = 0.75 and p₁ = 0.25, what is the Gini impurity?',
      ['0.1875', '0.375', '0.5', '0.75'],
      1,
      'Gini = 1 - (0.75² + 0.25²) = 1 - 0.625 = 0.375.',
    ),
    Question(
      'How is binary entropy calculated when both classes have non-zero probability?',
      [
        '-Σₖ pₖ log₂(pₖ)',
        'Σₖ pₖ²',
        '1 - max(pₖ)',
        'The number of samples divided by the number of features',
      ],
      0,
      'Entropy sums -pₖ log₂(pₖ) across classes; zero-probability terms contribute zero.',
    ),
    Question(
      'A candidate split has weighted child impurity 0.30 and parent impurity 0.50. What is its information gain?',
      ['0.20', '0.30', '0.50', '0.80'],
      0,
      'Gain is parent impurity minus weighted child impurity: 0.50 - 0.30 = 0.20.',
    ),
    Question(
      'Why are candidate thresholds placed between distinct adjacent sorted feature values?',
      [
        'No training sample lies between them, so the resulting partition is well-defined',
        'It guarantees that every child has equal size',
        'It makes the tree independent of labels',
        'It forces the split to use both features',
      ],
      0,
      'A midpoint separates the adjacent values without dividing identical feature values.',
    ),
    Question(
      'What does a larger minimum-samples-per-leaf value generally do?',
      [
        'Prevents leaves with very few training samples and limits tree complexity',
        'Forces every leaf to contain a single sample',
        'Removes the held-out test set',
        'Changes the feature coordinates',
      ],
      0,
      'A split is rejected if either child would contain fewer than the configured minimum.',
    ),
    Question(
      'Which observation is the strongest sign that a tree may be overfitting?',
      [
        'Training accuracy rises while held-out test accuracy falls',
        'Training and test accuracy are both unchanged',
        'The tree contains a root node',
        'The two classes use numeric labels',
      ],
      0,
      'A widening generalization gap suggests the tree is fitting training-specific patterns.',
    ),
    Question(
      'Is the test set used to choose the tree splits in this simulation?',
      [
        'No, the tree is fit on training samples and the test set is used only for evaluation',
        'Yes, every test label chooses a split threshold',
        'Only when Entropy is selected',
        'Only when the maximum depth is 1',
      ],
      0,
      'The stratified split is made before fitting; only training samples are passed to the learner.',
    ),
    Question(
      'What shape do axis-aligned decision-tree regions form in a two-feature plot?',
      [
        'Rectangular regions separated by vertical or horizontal boundaries',
        'Only concentric circles',
        'A single diagonal line',
        'A smooth curved boundary with no splits',
      ],
      0,
      'Each split thresholds one feature, creating vertical or horizontal partition lines.',
    ),
    Question(
      'Why does the accuracy-versus-depth chart evaluate every depth on the same split?',
      [
        'To make scores comparable while changing tree complexity',
        'To train on the test set at each depth',
        'To guarantee the deepest tree wins',
        'To change the class balance between runs',
      ],
      0,
      'Keeping train and test samples fixed isolates the effect of maximum depth.',
    ),
    Question(
      'Does selecting Entropy guarantee higher test accuracy than Gini?',
      [
        'No, both are split criteria and their test performance depends on the data',
        'Yes, Entropy always produces a smaller tree',
        'Yes, Entropy never overfits',
        'No, Entropy cannot train a decision tree',
      ],
      0,
      'The criteria can choose different splits, but neither guarantees better generalization.',
    ),
  ],
  references: [
    Reference(
      'Classification and Regression Trees',
      'Leo Breiman, Jerome Friedman, Richard Olshen, and Charles Stone (1984), Wadsworth.',
    ),
    Reference(
      'C4.5: Programs for Machine Learning',
      'J. Ross Quinlan (1993), Morgan Kaufmann.',
    ),
    Reference(
      'Decision Trees — scikit-learn User Guide',
      'scikit-learn documentation, Decision Trees section.',
    ),
  ],
);
