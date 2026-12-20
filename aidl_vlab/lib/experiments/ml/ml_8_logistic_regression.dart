import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_8_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml8Simulation();

/// ML-8 — Logistic Regression.
const Experiment ml8Experiment = Experiment(
  id: 29,
  code: 'ML-8',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-8-logistic-regression',
  title: 'Logistic Regression',
  tagline: 'Fit class probabilities with regularized gradient descent',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.show_chart_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFFA24D64)],
  aim: 'Train a logistic regression classifier with batch gradient descent, inspect its probability surface and cross-entropy loss, and compare the effects of L2 regularization, polynomial features, and threshold selection.',
  outcomes: [
    'Interpret sigmoid probabilities and binary cross-entropy',
    'Examine how learning rate and L2 regularization change learned weights',
    'Use quadratic features and a decision threshold to shape classification behavior',
  ],
  prerequisites: ['ML-4', 'ML-7'],
  unlocks: ['ML-9'],
  glossary: [
    GlossaryTerm('Log-Odds (Logit)', 'log(p/(1-p)) modeled as a linear function w^T x + b in logistic regression.'),
    GlossaryTerm('Binary Cross-Entropy', 'Convex classification loss -y*log(p) - (1-y)*log(1-p).'),
    GlossaryTerm('Lazy Learner', 'Algorithm like KNN that defers computation from training to query time.'),
    GlossaryTerm('Feature Scaling', 'Standardizing feature ranges so large-scale variables do not dominate distances.'),
  ],
  theory: [
    TheorySection(
      'Logistic Model and Sigmoid',
      'Logistic regression models the log-odds of a positive class as a linear combination of features. The sigmoid maps the logit to a probability between zero and one. The baseline uses a bias and the two input coordinates; the polynomial option adds squared and interaction terms.',
      equation: 'p(y=1|x) = σ(wᵀφ(x));   σ(z) = 1/(1 + e⁻ᶻ)',
      equationCaption: 'The model predicts a probability before applying a decision threshold.',
    ),
    TheorySection(
      'Binary Cross-Entropy',
      'Binary cross-entropy penalizes confident incorrect probabilities. Batch gradient descent computes the average gradient across training examples, updates the weights, and records the loss during training. The bias term is not regularized in this simulation.',
      equation: 'L = −(1/n) Σᵢ [yᵢ log pᵢ + (1−yᵢ)log(1−pᵢ)]',
      equationCaption: 'Lower training loss means better fit to the training labels, not necessarily better generalization.',
    ),
    TheorySection(
      'L2 Regularization and Feature Expansion',
      'L2 regularization adds a weight-dependent penalty to each non-bias gradient, discouraging large coefficients. Polynomial features let a linear model in the expanded feature space represent curved boundaries. Because squared features can magnify scale, regularization and learning rate influence optimization stability.',
      equation: 'wⱼ ← wⱼ − η[(1/n)Σᵢ(pᵢ−yᵢ)φⱼ(xᵢ) + λwⱼ]',
      equationCaption: 'For the bias coefficient, the penalty term is zero.',
    ),
    TheorySection(
      'Threshold, Confusion Matrix, and Generalization',
      'The probability threshold converts model scores into class labels. Raising it usually predicts fewer positives, which can increase precision while lowering recall. A held-out stratified test split is used for accuracy, precision, recall, and the confusion matrix; training loss is shown separately.',
      equation: 'ŷ = 1[p ≥ τ];   Precision = TP/(TP+FP);   Recall = TP/(TP+FN)',
      equationCaption: 'The test threshold τ is independent from gradient-descent fitting.',
    ),
  ],
  preTest: [
    Question(
      'What does the sigmoid function do in logistic regression?',
      [
        'Maps a real-valued logit to a probability between zero and one',
        'Sorts observations by feature value',
        'Removes the bias coefficient',
        'Calculates the test-set confusion matrix',
      ],
      0,
      'The sigmoid transforms a logit into a probability suitable for binary classification.',
    ),
    Question(
      'What does binary cross-entropy measure?',
      [
        'Disagreement between predicted probabilities and binary labels',
        'The number of input features',
        'The distance between training and test rows',
        'The fraction of features with missing values',
      ],
      0,
      'Cross-entropy penalizes probability predictions that assign low likelihood to the observed class.',
    ),
    Question(
      'What is the role of the learning rate in gradient descent?',
      [
        'Sets the step size used to update model weights',
        'Sets the number of test examples',
        'Chooses the classification threshold',
        'Changes the class labels',
      ],
      0,
      'The learning rate scales each gradient update.',
    ),
    Question(
      'What does L2 regularization do?',
      [
        'Penalizes large non-bias weights',
        'Adds more classes',
        'Removes the training set',
        'Forces every weight to one',
      ],
      0,
      'L2 adds a weight-proportional penalty to the gradient for non-bias coefficients.',
    ),
    Question(
      'Why add polynomial features?',
      [
        'To let a linear model in feature space represent curved boundaries',
        'To make every probability exactly 0.5',
        'To remove all interaction effects',
        'To avoid training the model',
      ],
      0,
      'Quadratic and interaction terms expand the model’s representational capacity.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Inspect the default probability heatmap, held-out points, training loss, and learned weights.',
      'The model is trained on the fixed stratified training partition and scored on held-out examples.',
    ),
    ProcedureStep(
      'Change the learning rate and compare the loss curve and final cross-entropy.',
      'Each setting retrains the deterministic batch-gradient-descent model.',
    ),
    ProcedureStep(
      'Adjust L2 regularization and inspect how learned coefficients and the probability surface change.',
      'The bias is excluded from the penalty while other coefficients are discouraged from growing too large.',
    ),
    ProcedureStep(
      'Enable quadratic features, then compare the curved decision boundary and six learned weights.',
      'The expanded model includes x1², x1×x2, and x2² in addition to bias and linear terms.',
    ),
    ProcedureStep(
      'Move the decision threshold and add or clear labeled training points on the plot.',
      'Threshold changes affect test labels only; added points are appended to training and cause an immediate refit.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What is the logistic regression logit before applying the sigmoid?',
      [
        'A weighted sum of the feature vector, including a bias',
        'The test accuracy multiplied by the number of rows',
        'The median of the target labels',
        'The squared residual for every point',
      ],
      0,
      'The model computes wᵀφ(x), then maps that value through the sigmoid.',
    ),
    Question(
      'Which probability corresponds to a logit of zero?',
      ['0.5', '0', '1', 'It depends on the number of features'],
      0,
      'The sigmoid at zero is 1/(1+e⁰)=0.5.',
    ),
    Question(
      'How does the simulation update a weight during batch gradient descent?',
      [
        'Subtract the learning rate times the average data gradient and regularization penalty',
        'Add the current test accuracy',
        'Set it to the largest feature value',
        'Randomly resample it after each epoch',
      ],
      0,
      'Each epoch computes the full-batch gradient and applies the configured learning rate.',
    ),
    Question(
      'Which coefficient is not penalized by L2 in this experiment?',
      ['The bias term', 'The x1 coefficient', 'The x2 coefficient', 'The x1² coefficient'],
      0,
      'The penalty is explicitly zero for feature index zero, the bias.',
    ),
    Question(
      'When does the simulation record cross-entropy during training?',
      [
        'Every five epochs and on the final epoch',
        'Only when accuracy is exactly one',
        'Before every weight update',
        'Only once at initialization',
      ],
      0,
      'Loss is recorded at epochs divisible by five and at the final epoch.',
    ),
    Question(
      'What effect can quadratic terms have on the decision boundary?',
      [
        'Allow curved boundaries in the original two-feature plane',
        'Guarantee a straight line',
        'Disable probability predictions',
        'Remove the test set',
      ],
      0,
      'The model remains linear in weights but is nonlinear in the original inputs after feature expansion.',
    ),
    Question(
      'What happens when the decision threshold rises?',
      [
        'Fewer samples typically meet the cutoff for class 1',
        'The model receives more training examples',
        'The sigmoid becomes a different function',
        'All class-0 test points become class 1',
      ],
      0,
      'A higher cutoff requires a larger predicted class-1 probability.',
    ),
    Question(
      'What does precision measure?',
      [
        'The fraction of predicted positive points that are actually positive',
        'The fraction of actual positives that were found',
        'The fraction of the training set held out',
        'The average training loss',
      ],
      0,
      'Precision is TP/(TP+FP).',
    ),
    Question(
      'How are manually added points used?',
      [
        'Appended to the training set, followed by immediate retraining',
        'Added to the held-out test set only',
        'Used only to change the chart colors',
        'Ignored until the app restarts',
      ],
      0,
      'The point interaction adds a labeled training sample and recomputes the model.',
    ),
    Question(
      'What is the purpose of the confusion matrix?',
      [
        'Show true and false predictions by actual and predicted class',
        'Show the covariance of the input features',
        'Show the learned weights in sorted order',
        'Show every training-loss value',
      ],
      0,
      'The matrix separates true negatives, false positives, false negatives, and true positives.',
    ),
  ],
  references: [
    Reference(
      'The Regression Analysis of Binary Sequences',
      'David R. Cox (1958), Journal of the Royal Statistical Society: Series B, 20(2), 215–232.',
    ),
    Reference(
      'The Elements of Statistical Learning',
      'Trevor Hastie, Robert Tibshirani, and Jerome Friedman (2009), 2nd edition, Springer.',
    ),
    Reference(
      'Pattern Recognition and Machine Learning',
      'Christopher M. Bishop (2006), Springer.',
    ),
  ],
);
