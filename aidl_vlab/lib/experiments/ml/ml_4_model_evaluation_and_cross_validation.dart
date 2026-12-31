import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_4_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml4Simulation();

/// ML-4 — Model Evaluation and Cross-Validation.
const Experiment ml4Experiment = Experiment(
  id: 25,
  code: 'ML-4',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-4-model-evaluation-and-cross-validation',
  title: 'Model Evaluation & Cross-Validation',
  tagline: 'Estimate performance with hold-out and K-fold validation',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 20,
  icon: Icons.analytics_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFFA24D64)],
  aim: 'Estimate generalization with a stratified hold-out set and K-fold validation, then inspect how a decision threshold changes classification metrics.',
  outcomes: [
    'Separate model training from held-out evaluation and preserve class balance',
    'Interpret a confusion matrix and derive accuracy, precision, recall, and F1',
    'Compare K-fold scores and trace threshold trade-offs on an ROC curve',
  ],
  prerequisites: ['ML-2'],
  unlocks: ['ML-6', 'ML-7', 'ML-8', 'ML-11', 'DL-2'],
  glossary: [
    GlossaryTerm(
      'MCAR / MAR / MNAR',
      'Missing Completely At Random, Missing At Random, and Missing Not At Random.',
    ),
    GlossaryTerm(
      'MICE',
      'Multivariate Imputation by Chained Equations modeling each missing feature iteratively.',
    ),
    GlossaryTerm(
      'KNN Imputation',
      'Filling missing entries using weighted values from the k nearest complete neighbors.',
    ),
    GlossaryTerm(
      'Missingness Indicator',
      'Binary feature flagging whether a value was originally absent.',
    ),
  ],
  theory: [
    TheorySection(
      'Hold-Out Evaluation',
      'A hold-out evaluation separates training examples from examples used to estimate performance. The website lab uses a deterministic 5-nearest-neighbor classifier. It shuffles each class independently before splitting, so the training and test partitions both contain examples from each class.',
      equation: 'Train ∩ Test = ∅',
      equationCaption: 'The test partition must not be used to fit the model.',
    ),
    TheorySection(
      'Stratified K-Fold Validation',
      'K-fold validation divides the observations into K folds. Each round holds one fold out for validation and trains on the remaining K−1 folds; every observation is used for validation once. The lab distributes examples from each class across folds and reports each validation accuracy separately.',
      equation: 'CV accuracy = (1/K) Σₖ accuracyₖ',
      equationCaption:
          'Fold-to-fold variation reveals sensitivity to the particular split.',
    ),
    TheorySection(
      'Confusion Matrix and Metrics',
      'At a chosen threshold, predicted labels can be summarized as true positives, true negatives, false positives, and false negatives. Precision measures how many predicted positives are correct; recall measures how many actual positives were found. F1 is their harmonic mean. In this lab, a metric with a zero denominator is defined as zero.',
      equation: 'Accuracy = (TP + TN)/N; Precision = TP/(TP + FP); Recall = TP/(TP + FN); F1 = 2PR/(P + R)',
      equationCaption: 'A confusion matrix makes the types of errors visible, not just their total rate.',
    ),
    TheorySection(
      'Thresholds and ROC Curves',
      'The KNN model assigns each test sample a class-1 score from the fraction of positive labels among its five nearest training neighbors. The threshold converts this score into a class prediction. Raising or lowering the threshold changes the false-positive and true-positive rates; the ROC curve traces these operating points. Any preprocessing or tuning must be fitted inside each training fold to avoid leakage.',
      equation: 'FPR = FP/(FP + TN); TPR = TP/(TP + FN)',
      equationCaption: 'The ROC curve plots TPR against FPR as the decision threshold varies.',
    ),
  ],
  preTest: [
    Question(
      'Why reserve a test set when evaluating a classifier?',
      [
        'To estimate performance on examples not used to fit the model',
        'To guarantee every prediction is correct',
        'To increase the number of training labels',
        'To remove the need for validation',
      ],
      0,
      'A held-out test set provides an estimate of generalization to unseen examples.',
    ),
    Question(
      'What does stratified splitting preserve?',
      [
        'Approximately the class proportions in each partition',
        'The original order of every row',
        'The same features in every sample',
        'A perfect accuracy score',
      ],
      0,
      'Stratification splits each class separately so train and test retain examples from each class.',
    ),
    Question(
      'What is one round of K-fold cross-validation?',
      [
        'Train on K−1 folds and validate on the remaining fold',
        'Train on every fold and validate on the test labels',
        'Use one sample for training and discard the rest',
        'Repeat one fixed train/test split K times without changing it',
      ],
      0,
      'Each round holds one fold out and uses all other folds for training.',
    ),
    Question(
      'What does recall measure?',
      [
        'The fraction of actual positives that were correctly identified',
        'The fraction of predicted positives that were correct',
        'The fraction of all samples in the training set',
        'The number of true negatives',
      ],
      0,
      'Recall is TP divided by TP plus FN.',
    ),
    Question(
      'What happens when the positive-class decision threshold increases?',
      [
        'Fewer samples are predicted as positive, typically lowering recall',
        'Every sample is predicted positive',
        'The training data changes',
        'The number of cross-validation folds doubles',
      ],
      0,
      'A higher score cutoff makes positive predictions less frequent and usually reduces recall.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Inspect the default stratified 75/25 train/test split and the filled versus outlined class dots.',
      'The two classes are shuffled and split separately to retain both classes on each side.',
    ),
    ProcedureStep(
      'Change the training share and compare the sizes of the train and held-out test sets.',
      'The deterministic split is recomputed while keeping class proportions stratified.',
    ),
    ProcedureStep(
      'Select different folds in the K-fold panel and compare their validation accuracies.',
      'Each fold is used once for validation while the remaining folds train the same 5-NN classifier.',
    ),
    ProcedureStep(
      'Move the decision threshold and observe the confusion matrix and accuracy, precision, recall, and F1.',
      'Each score is thresholded into a class prediction; zero-denominator metrics are reported as zero.',
    ),
    ProcedureStep(
      'Increase or decrease the positive-class share and trace the operating point on the ROC curve.',
      'Class imbalance and the score threshold affect error rates; evaluate these alongside, not instead of, the data split design.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What is the main purpose of a held-out test partition?',
      [
        'Estimate how the fitted model performs on unseen examples',
        'Choose training labels after fitting',
        'Guarantee that the model has no bias',
        'Replace all cross-validation rounds',
      ],
      0,
      'The test set is held apart from fitting to provide a final generalization estimate.',
    ),
    Question(
      'How does the simulation construct its default train/test split?',
      [
        'Shuffle each class separately, then split each class by the training share',
        'Sort all samples by x and take the first half',
        'Put all class-1 samples in the test set',
        'Use the same sample in both partitions',
      ],
      0,
      'Separate class-wise shuffling keeps both classes represented in both partitions.',
    ),
    Question(
      'In five-fold validation, how many folds are used for training in each round?',
      ['Four', 'One', 'Five', 'Zero'],
      0,
      'One fold is held out for validation and the other four folds train the model.',
    ),
    Question(
      'What is precision?',
      ['TP / (TP + FP)', 'TP / (TP + FN)', '(TP + TN) / N', 'FP / (FP + TN)'],
      0,
      'Precision is the proportion of predicted positives that are truly positive.',
    ),
    Question(
      'What is recall?',
      ['TP / (TP + FN)', 'TP / (TP + FP)', 'TN / (TN + FN)', '(FP + FN) / N'],
      0,
      'Recall is the proportion of actual positive samples found by the classifier.',
    ),
    Question(
      'How is the F1-score computed from precision P and recall R?',
      ['2PR / (P + R)', '(P + R) / 2', 'P × R', 'P / (P + R)'],
      0,
      'F1 is the harmonic mean of precision and recall, and is zero if their sum is zero.',
    ),
    Question(
      'What does raising the classification threshold generally do?',
      [
        'Requires stronger class-1 evidence, reducing the number of positive predictions',
        'Adds more training samples',
        'Changes the cross-validation fold membership',
        'Makes all test scores equal',
      ],
      0,
      'A score must meet a higher cutoff to be predicted as class 1.',
    ),
    Question(
      'Which rates are plotted on a binary-classification ROC curve?',
      [
        'True-positive rate against false-positive rate',
        'Precision against training time',
        'Accuracy against fold size',
        'False-negative count against true-negative count',
      ],
      0,
      'ROC displays the true-positive rate versus the false-positive rate across thresholds.',
    ),
    Question(
      'What is the simulation’s convention when a metric denominator is zero?',
      [
        'Return zero',
        'Return infinity',
        'Discard the whole evaluation',
        'Reuse the previous threshold’s value',
      ],
      0,
      'Its safe division helper returns zero for a zero denominator.',
    ),
    Question(
      'How can data leakage be avoided during cross-validation?',
      [
        'Fit preprocessing and tune choices using only each round’s training folds',
        'Use the validation fold to calculate training statistics',
        'Include the test set in every training fold',
        'Select the best threshold on the final test labels',
      ],
      0,
      'Any learned preprocessing or model selection should stay within the training portion of each validation round.',
    ),
  ],
  references: [
    Reference(
      'Cross-validation: evaluating estimator performance',
      'scikit-learn User Guide, Model selection and evaluation.',
    ),
    Reference(
      'A Study of Cross-Validation and Bootstrap for Accuracy Estimation and Model Selection',
      'Ron Kohavi (1995), Proceedings of the 14th International Joint Conference on Artificial Intelligence.',
    ),
    Reference(
      'An Introduction to ROC Analysis',
      'Tom Fawcett (2006), Pattern Recognition Letters, 27(8), 861–874.',
    ),
  ],
);
