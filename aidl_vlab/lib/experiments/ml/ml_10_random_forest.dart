import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_10_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml10Simulation();

/// ML-10 — Random Forest.
const Experiment ml10Experiment = Experiment(
  id: 31,
  code: 'ML-10',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-10-random-forest',
  title: 'Random Forest',
  tagline: 'Explore bootstrap aggregation and randomized trees',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.workspaces_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFFA24D64)],
  aim: 'Build a forest of randomized decision trees and examine how bootstrap samples, feature selection, and majority voting affect predictions, error estimates, and feature importance.',
  outcomes: [
    'Explain how bootstrap aggregation and random feature subsets diversify decision trees',
    'Compare training accuracy, held-out test accuracy, and out-of-bag error',
    'Inspect a tree, its probabilistic decision boundary, and normalized impurity importance',
  ],
  prerequisites: ['ST-9', 'SC-5', 'ML-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Inertia (WCSS)',
      'Within-cluster sum of squared distances minimized by K-Means.',
    ),
    GlossaryTerm(
      'DBSCAN',
      'Density-Based Spatial Clustering grouping core points and marking sparse outliers as noise.',
    ),
    GlossaryTerm(
      'Gaussian Mixture (GMM)',
      'Probabilistic model representing data as a weighted sum of Gaussian components.',
    ),
    GlossaryTerm(
      'Silhouette Score',
      'Cluster quality index in [-1, 1] comparing intra-cluster cohesion to nearest-cluster separation.',
    ),
  ],
  theory: [
    TheorySection(
      'Decision Trees and Gini Impurity',
      'A classification tree recursively divides a feature space into regions. At each node, candidate feature thresholds are evaluated by the reduction in Gini impurity, which measures class mixing. A maximum depth and minimum leaf size constrain tree growth.',
      equation: 'Gini(S) = 1 − Σₖ pₖ²',
      equationCaption: 'A pure node has Gini impurity zero.',
    ),
    TheorySection(
      'Bootstrap Aggregation',
      'Each tree in a random forest is trained on a bootstrap sample formed by drawing training examples with replacement. Some examples are repeated and others are omitted. Averaging class probabilities across independently randomized trees reduces the variance of a single tree.',
      equation: 'p̂(y=1|x) = (1/B) Σᵦ p̂ᵦ(y=1|x)',
      equationCaption:
          'The ensemble averages the probability estimates of B trees.',
    ),
    TheorySection(
      'Random Feature Subsets',
      'At each candidate split, the tree considers a randomly selected subset of input features instead of always choosing from every feature. This reduces correlation between trees, making their errors less likely to move together and improving the benefit of averaging.',
      equation: 'ŷ(x) = 𝟙[p̂(y=1|x) ≥ 0.5]',
      equationCaption: 'The forest predicts class 1 when the average probability reaches one half.',
    ),
    TheorySection(
      'Out-of-Bag Error and Feature Importance',
      'A training example omitted from a particular bootstrap sample can be evaluated by that tree. Aggregating these out-of-bag predictions gives an internal error estimate without using the held-out test split. Mean decrease in impurity sums each split’s weighted gain by feature; it describes model usage, not causality.',
      equation: 'OOB error = errors among examples with ≥1 OOB vote / available examples',
      equationCaption:
          'Impurity importance is normalized across the forest in this lab.',
    ),
  ],
  preTest: [
    Question(
      'What is the main idea behind a random forest?',
      [
        'Average predictions from diverse randomized decision trees',
        'Use one deep tree without any randomization',
        'Replace every feature with a cluster label',
        'Fit one linear boundary to all samples',
      ],
      0,
      'A random forest combines decision trees trained with bootstrap samples and randomized feature subsets.',
    ),
    Question(
      'What does bootstrap sampling do?',
      [
        'Draws training examples with replacement',
        'Removes every duplicate example',
        'Uses only the test set for each tree',
        'Shuffles feature names without sampling points',
      ],
      0,
      'Bootstrap samples have the same size as the training data, with some observations repeated and others omitted.',
    ),
    Question(
      'Why are random feature subsets used in a forest?',
      [
        'To make trees less correlated',
        'To guarantee every tree has the same splits',
        'To remove the need for labels',
        'To make every tree linear',
      ],
      0,
      'Random feature selection diversifies the trees so their errors are less correlated.',
    ),
    Question(
      'What does an out-of-bag prediction use?',
      [
        'Trees whose bootstrap sample omitted that training example',
        'Only examples from the held-out test set',
        'The average feature value',
        'A tree trained on every copy of that example',
      ],
      0,
      'A sample can be evaluated by trees that did not include it in their bootstrap training sample.',
    ),
    Question(
      'What does Gini impurity measure?',
      [
        'Class mixing within a tree node',
        'The number of trees in the ensemble',
        'The distance between feature columns',
        'The held-out test fraction',
      ],
      0,
      'Gini impurity is zero for a pure node and increases as class proportions become mixed.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Inspect the default forest and compare training accuracy, test accuracy, and out-of-bag error.',
      'Test accuracy uses held-out generated samples; OOB error aggregates predictions from trees that omitted each training sample.',
    ),
    ProcedureStep(
      'Change the number of trees and observe the error curves and ensemble boundary.',
      'Each curve point shows the forest after adding that number of trees.',
    ),
    ProcedureStep(
      'Adjust maximum tree depth and features tried at each split.',
      'Depth controls individual tree complexity; feature subsampling influences diversity.',
    ),
    ProcedureStep(
      'Disable bootstrap sampling and compare the OOB metric and tree behavior.',
      'Without bootstrap samples, there are no omitted training observations for OOB estimates.',
    ),
    ProcedureStep(
      'Increase dataset noise and review one tree, the forest boundary, and feature importance.',
      'Importance reflects weighted impurity reductions and is not evidence that a feature causes the labels.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How does the simulation construct its default binary dataset?',
      [
        'Two noisy interleaving moon-shaped classes',
        'Three Gaussian clusters with known IDs',
        'A single circular class with no noise',
        'A grid of uniformly distributed labels',
      ],
      0,
      'The website uses a seeded two-moons dataset and adds normally distributed noise.',
    ),
    Question(
      'When does a candidate tree split stop growing in this lab?',
      [
        'At the maximum depth, a pure node, or too few samples to split',
        'Only when all feature values are equal across the whole dataset',
        'As soon as a bootstrap duplicate appears',
        'Only after the test accuracy reaches 100%',
      ],
      0,
      'Tree growth is limited by maximum depth, pure class nodes, and the minimum leaf sample requirement.',
    ),
    Question(
      'What is the Gini impurity of a pure binary node?',
      ['0', '0.5', '1', 'It depends on the number of trees'],
      0,
      'For a pure node one class probability is one, so 1 − Σpₖ² is zero.',
    ),
    Question(
      'How is the forest probability for class 1 calculated?',
      [
        'As the mean of the individual trees’ class-1 probabilities',
        'As the largest feature value',
        'As the product of all tree depths',
        'As the training error of the first tree',
      ],
      0,
      'The forest averages tree probabilities and classifies at a threshold of 0.5.',
    ),
    Question(
      'Which samples contribute to a tree’s out-of-bag predictions?',
      [
        'Training samples not drawn into that tree’s bootstrap sample',
        'All held-out test samples only',
        'Only samples that were duplicated',
        'Samples selected as the tree’s split features',
      ],
      0,
      'Each bootstrap tree can vote for training examples omitted from its own sample.',
    ),
    Question(
      'What happens when bootstrap sampling is disabled?',
      [
        'OOB error is unavailable',
        'Test accuracy is set to zero',
        'Every tree becomes a stump',
        'The model no longer uses features',
      ],
      0,
      'Without bootstrap sampling, every tree uses the full training data and no examples are out of bag.',
    ),
    Question(
      'How does the tree choose among candidate split thresholds?',
      [
        'It selects a split with the largest positive Gini impurity reduction',
        'It always picks the midpoint of the full feature range',
        'It chooses the threshold with the most test errors',
        'It selects a split at random after fitting',
      ],
      0,
      'The tree searches valid thresholds and keeps the best positive weighted Gini gain among selected features.',
    ),
    Question(
      'What does the number of features tried per split control?',
      [
        'How many randomly selected features are considered at a tree node',
        'How many classes appear in the dataset',
        'The number of held-out samples',
        'The number of bootstrap draws per tree',
      ],
      0,
      'The feature-subset size controls which feature candidates can be evaluated at each split.',
    ),
    Question(
      'How is impurity feature importance computed in the simulation?',
      [
        'Sum each split gain weighted by its sample count, then normalize',
        'Count the number of times a feature appears in the dataset',
        'Use held-out labels to rank features by accuracy',
        'Use the largest absolute feature value',
      ],
      0,
      'The lab sums each split’s gain times its sample count across all trees and normalizes the totals.',
    ),
    Question(
      'Why should impurity-based feature importance not be interpreted as causality?',
      [
        'It describes how the fitted trees used features, not the effect of interventions',
        'It is calculated from random numbers only',
        'It always assigns equal importance to every feature',
        'It is the same quantity as OOB error',
      ],
      0,
      'Impurity importance can be biased and reflects split usage rather than causal effects.',
    ),
  ],
  references: [
    Reference(
      'Random Forests',
      'Leo Breiman (2001), Machine Learning, 45, 5–32.',
    ),
    Reference(
      'Random Decision Forests',
      'Tin Kam Ho (1995), Proceedings of the 3rd International Conference on Document Analysis and Recognition, 278–282.',
    ),
    Reference(
      'Classification and Regression Trees',
      'Leo Breiman, Jerome H. Friedman, Richard A. Olshen, and Charles J. Stone (1984), Wadsworth.',
    ),
  ],
);
