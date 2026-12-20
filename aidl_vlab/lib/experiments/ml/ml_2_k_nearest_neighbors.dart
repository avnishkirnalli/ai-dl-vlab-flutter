import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_2_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml2Simulation();

/// ML-2 — K-Nearest Neighbors.
const Experiment ml2Experiment = Experiment(
  id: 23,
  code: 'ML-2',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-2-k-nearest-neighbors',
  title: 'K-Nearest Neighbors',
  tagline: 'Explore distance, voting, and feature scaling',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.assessment_rounded,
  gradient: [Color(0xFF558B2F), Color(0xFF33691E)],
  aim: 'Classify an interactive query using nearby labeled training examples, then investigate how neighborhood size, distance metrics, voting, and feature scaling change the prediction.',
  outcomes: [
    'Explain how k and the selected distance metric determine a query neighborhood',
    'Compare equal voting with inverse-distance weighting, including exact matches',
    'Use training-only standardization and compare training with held-out accuracy',
  ],
  prerequisites: ['ST-3', 'ML-1'],
  unlocks: ['ML-4', 'ML-6', 'ML-8', 'ML-9', 'DL-2'],
  glossary: [
    GlossaryTerm(
      'Cross-Validation',
      'Evaluating generalization across K rotating validation folds.',
    ),
    GlossaryTerm('Confusion Matrix', 'Table of TP, FP, TN, and FN counts.'),
    GlossaryTerm(
      'ROC-AUC',
      'Area under the True Positive vs False Positive rate curve across all thresholds.',
    ),
    GlossaryTerm(
      'Data Leakage',
      'Invalid use of validation/test statistics during training or scaling.',
    ),
  ],
  theory: [
    TheorySection(
      'Neighborhood Classification',
      'K-nearest neighbors is a non-parametric classifier that stores labeled training examples. For a query, it ranks training points by distance and predicts from the labels of the k closest examples. The model has no learned global decision surface; its boundary follows the local training data.',
      equation: 'ŷ(x) = mode{yᵢ : xᵢ ∈ Nₖ(x)}',
      equationCaption:
          'Nₖ(x) is the set of k training examples nearest to query x.',
    ),
    TheorySection(
      'Distance Metrics and Voting',
      'Euclidean distance measures straight-line separation; Manhattan distance sums absolute feature-wise differences. Equal voting gives each neighbor one vote. In inverse-distance voting, closer neighbors receive more influence. When one or more selected neighbors are effectively exact matches, the simulation uses only those exact neighbors to avoid division by zero.',
      equation: 'd₂(x,z)=√Σⱼ(xⱼ−zⱼ)²   d₁(x,z)=Σⱼ|xⱼ−zⱼ|',
      equationCaption:
          'The label is selected from the class with the larger total vote.',
    ),
    TheorySection(
      'Feature Scaling',
      'KNN relies directly on distances, so a feature with a larger numeric scale can dominate neighborhood selection. Standardization subtracts each feature mean and divides by its standard deviation. Fit those statistics on the training data, then apply the same transformation to queries and held-out examples.',
      equation: 'zⱼ = (xⱼ − μⱼ,train) / σⱼ,train',
      equationCaption:
          'A constant training feature uses a safe unit deviation.',
    ),
    TheorySection(
      'Choosing k and Evaluating',
      'Small k produces a flexible, local boundary that can react to individual examples; larger k smooths predictions but may miss local patterns. Compare accuracy across k on a fixed training/held-out split. The held-out examples estimate performance and should not be repeatedly used to tune k.',
      equation: 'Accuracy = correctly classified examples / evaluated examples',
      equationCaption:
          'The simulation plots training and held-out accuracy for k = 1…15.',
    ),
  ],
  preTest: [
    Question(
      'How does K-nearest neighbors classify a query?',
      [
        'By voting among the labels of nearby training examples',
        'By fitting one global linear equation',
        'By selecting a random class',
        'By averaging the example IDs',
      ],
      0,
      'KNN finds nearby labeled training points and predicts from their labels.',
    ),
    Question(
      'What does k control in KNN?',
      [
        'The number of nearby training examples used to vote',
        'The number of features in the dataset',
        'The distance metric',
        'The number of held-out samples',
      ],
      0,
      'The parameter k sets how many nearest training examples participate in the prediction.',
    ),
    Question(
      'Which distance is the straight-line distance between two points?',
      ['Euclidean', 'Manhattan', 'Hamming', 'Cosine'],
      0,
      'Euclidean distance is the square root of the sum of squared feature differences.',
    ),
    Question(
      'What does inverse-distance voting do?',
      [
        'Gives closer neighbors greater influence',
        'Gives every neighbor an identical vote',
        'Removes the nearest neighbor',
        'Changes the labels before voting',
      ],
      0,
      'The vote weight is inversely related to distance, so closer examples contribute more.',
    ),
    Question(
      'Why can feature scaling affect a KNN result?',
      [
        'It can change which examples are nearest',
        'It changes every class label',
        'It fixes k at one',
        'It removes the need for distances',
      ],
      0,
      'Features with large numeric ranges can dominate distance unless their scales are considered.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Begin with k = 5, Euclidean distance, equal voting, and feature scaling disabled.',
      'The two-moons dataset is generated reproducibly and split by class into 68 training and 22 held-out examples.',
    ),
    ProcedureStep(
      'Drag the query marker across both decision regions and note its predicted class and nearest examples.',
      'The predicted class, neighbor highlights, and query coordinates update as the marker moves.',
    ),
    ProcedureStep(
      'Change k from a small value to a larger value and compare the decision regions and accuracy-by-k chart.',
      'A small neighborhood can create a locally flexible boundary; larger k smooths predictions.',
    ),
    ProcedureStep(
      'Switch between Euclidean and Manhattan distance, then enable feature standardization.',
      'Distance rankings and predictions can change when the metric or scale changes.',
    ),
    ProcedureStep(
      'Select Draw Class 0 or Draw Class 1, tap the plot to add examples, then clear them.',
      'New labeled training points immediately affect the query prediction and the displayed decision regions.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What does Manhattan distance sum?',
      [
        'Absolute feature-wise differences',
        'Squared differences',
        'Class labels',
        'Feature means',
      ],
      0,
      'Manhattan distance is the sum of absolute differences across features.',
    ),
    Question(
      'If k is larger, how does the KNN boundary generally change?',
      [
        'It becomes smoother by combining more neighbors',
        'It becomes a single fixed line',
        'It ignores the training data',
        'It always becomes more accurate',
      ],
      0,
      'A larger neighborhood averages over more examples and usually smooths local variation.',
    ),
    Question(
      'What is standardized when feature scaling is enabled?',
      [
        'Each feature using its training mean and standard deviation',
        'The labels using their class frequency',
        'The query using test-set statistics',
        'The distances using the largest pairwise value',
      ],
      0,
      'The simulation standardizes each coordinate using statistics computed on the training points.',
    ),
    Question(
      'Which vote wins when the two class vote totals are equal?',
      ['Class 0', 'Class 1', 'A third class', 'The query is discarded'],
      0,
      'The implementation predicts class 1 only when its vote is strictly greater; ties go to class 0.',
    ),
    Question(
      'How are inverse-distance votes handled when selected neighbors include an exact match?',
      [
        'Only exact-match neighbors cast votes',
        'All non-exact neighbors receive infinite weight',
        'The exact match is ignored',
        'The distance metric changes automatically',
      ],
      0,
      'Exact matches are used separately to avoid division by zero and determine the weighted prediction.',
    ),
    Question(
      'Why does this lab keep held-out examples separate from the KNN training points?',
      [
        'To estimate performance on examples not used to fit the classifier',
        'To make every point a neighbor',
        'To set the class labels',
        'To calculate training means from test data',
      ],
      0,
      'Held-out examples provide an evaluation of generalization without being used as neighbors during fitting.',
    ),
    Question(
      'How does the simulation map a plotted point to data coordinates?',
      [
        'It maps the plot position into the displayed feature ranges',
        'It uses the pixel coordinates as class labels',
        'It moves the point to the nearest centroid',
        'It rescales the label instead of the features',
      ],
      0,
      'Pointer coordinates are clamped to the plot and transformed into the corresponding x1 and x2 values.',
    ),
    Question(
      'What happens when a new class-labeled point is drawn on the plot?',
      [
        'It is added to the training set and affects later predictions',
        'It is added only to the held-out test set',
        'It changes the value of k',
        'It is ignored until the app restarts',
      ],
      0,
      'Drawn points are appended to training examples, where they can become neighbors and alter the boundary.',
    ),
    Question(
      'What does the accuracy-by-k chart compare?',
      [
        'Training and held-out accuracy for k values 1 through 15',
        'Precision and recall for one fixed threshold',
        'Accuracy for different feature counts',
        'The number of neighbors in each class only',
      ],
      0,
      'The chart evaluates both training and fixed held-out examples across k=1…15.',
    ),
    Question(
      'Why should held-out accuracy not be repeatedly used to choose k?',
      [
        'Repeated tuning can leak test information and make its score optimistic',
        'The test set cannot include labels',
        'The value of k is not configurable',
        'The training accuracy must equal the test accuracy',
      ],
      0,
      'Use training/validation data for model selection and reserve held-out examples for an unbiased final estimate.',
    ),
  ],
  references: [
    Reference(
      'An Introduction to Statistical Learning: Classification',
      'Gareth James, Daniela Witten, Trevor Hastie, and Robert Tibshirani (2nd ed.), Springer.',
    ),
    Reference(
      'The Elements of Statistical Learning: Nearest Neighbors',
      'Trevor Hastie, Robert Tibshirani, and Jerome Friedman (2nd ed.), Springer.',
    ),
    Reference(
      'Nearest Neighbor Pattern Classification',
      'T. M. Cover and P. E. Hart (1967), IEEE Transactions on Information Theory, 13(1), 21–27.',
    ),
  ],
);
