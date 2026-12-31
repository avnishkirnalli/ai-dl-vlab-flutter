import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_6_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml6Simulation();

/// ML-6 — Missing Data Imputation.
const Experiment ml6Experiment = Experiment(
  id: 27,
  code: 'ML-6',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-6-missing-data-imputation',
  title: 'Missing Data Imputation',
  tagline: 'Compare mean, median, and KNN imputation',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.healing_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFF74243A)],
  aim: 'Compare simple and feature-aware strategies for filling hidden target values, assess imputation error against known ground truth, and examine downstream prediction.',
  outcomes: [
    'Distinguish random missingness from feature-dependent missingness',
    'Compare mean, median, and standardized-distance KNN imputations using RMSE and MAE',
    'Evaluate the downstream effect of imputing versus dropping incomplete training rows',
  ],
  prerequisites: ['ML-2', 'ML-4'],
  unlocks: ['ML-7', 'ML-11'],
  glossary: [
    GlossaryTerm(
      'Bagging',
      'Bootstrap Aggregating: training base models on resampled datasets and averaging predictions.',
    ),
    GlossaryTerm(
      'Out-of-Bag (OOB)',
      '~36.8% of training samples omitted from a bootstrap draw, usable for validation.',
    ),
    GlossaryTerm(
      'Feature Subsampling',
      'Restricting each tree split to a random subset of features to reduce correlation.',
    ),
    GlossaryTerm(
      'Stacking',
      'Training a meta-model over out-of-fold predictions from diverse base estimators.',
    ),
  ],
  theory: [
    TheorySection(
      'Missingness Mechanisms',
      'Missing Completely At Random (MCAR) means missingness is unrelated to observed or unobserved values. Missing At Random (MAR) depends on observed information, while Missing Not At Random (MNAR) depends on the missing value itself or other unobserved information. This simulation contrasts random row masking with a mask selected from an observed feature; the latter is feature-dependent and illustrates selection bias.',
      equation: 'P(M = 1 | Xobserved, Xmissing) = P(M = 1)  (MCAR)',
      equationCaption: 'M is the missingness indicator; MAR and MNAR relax this independence.',
    ),
    TheorySection(
      'Single-Value Imputation',
      'Mean imputation fills every missing target with the observed-target average; median imputation uses the observed median and is less sensitive to extreme values. Both methods are simple but compress variation and can distort relationships between variables. The hidden original values let this lab compare their estimates directly.',
      equation: 'x̂missing = mean(Xobserved)  or  median(Xobserved)',
      equationCaption: 'Statistics are computed from observed rows only.',
    ),
    TheorySection(
      'K-Nearest-Neighbor Imputation',
      'KNN imputation finds observed rows with similar input features and averages their known targets. This simulation standardizes the two inputs using population means and standard deviations computed from observed rows, then averages the five nearest target scores. Exact feature matches are averaged before non-exact neighbors; tied distances keep the original row order.',
      equation: 'x̂ᵢ = (1/k) Σⱼ∈Nₖ(i) yⱼ,   k = 5',
      equationCaption:
          'Distances are Euclidean after per-feature standardization.',
    ),
    TheorySection(
      'Error, Downstream Use, and Leakage',
      'RMSE penalizes larger errors more strongly than MAE; both are measured only on deliberately hidden values with known truth. Downstream evaluation compares a 5-NN predictor trained on observed rows against one trained after filling missing targets. In real pipelines, imputation statistics and neighbor models must be fit inside each training fold, never on held-out data.',
      equation: 'RMSE = √mean((x̂ − x)²);   MAE = mean(|x̂ − x|)',
      equationCaption: 'A lower error is better for the same hidden-value set.',
    ),
  ],
  preTest: [
    Question(
      'What does MCAR mean?',
      [
        'Missingness is independent of observed and unobserved data values',
        'Missingness depends only on the missing value',
        'Missingness is caused by the imputation method',
        'Every row has a missing value',
      ],
      0,
      'MCAR means the probability of missingness does not depend on data values.',
    ),
    Question(
      'Which statistic is less sensitive to extreme observed values?',
      ['Median', 'Mean', 'Maximum', 'Sum'],
      0,
      'The median is based on rank and is more robust to outliers than the mean.',
    ),
    Question(
      'What information does KNN imputation use to estimate a missing target?',
      [
        'Targets of nearby rows based on their input features',
        'The hidden target value itself',
        'Only the row number',
        'A random class label',
      ],
      0,
      'KNN finds similar rows in feature space and uses their observed target values.',
    ),
    Question(
      'What does RMSE do compared with MAE?',
      [
        'Penalizes larger residuals more strongly by squaring them',
        'Ignores all large errors',
        'Measures only the number of missing rows',
        'Uses the median residual instead of a mean',
      ],
      0,
      'Squaring residuals before averaging makes RMSE more sensitive to large errors.',
    ),
    Question(
      'Why should imputation be fitted within each training fold?',
      [
        'To prevent held-out information from leaking into training',
        'To ensure each fold has the same row IDs',
        'To increase the missing-value percentage',
        'To make all imputations equal',
      ],
      0,
      'Fitting the imputer using validation or test rows leaks information into the model.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Inspect the default 20% MCAR mask and compare the true, observed, and imputed score columns.',
      'The original target values are retained as ground truth while selected scores are hidden from the imputers.',
    ),
    ProcedureStep(
      'Change the missing percentage and compare the hidden count and each method’s error.',
      'Mean, median, and KNN are recalculated from the values still observed.',
    ),
    ProcedureStep(
      'Switch to feature-dependent missingness and inspect which rows are hidden.',
      'Rows with larger Feature B values are selected first, creating a non-random mask.',
    ),
    ProcedureStep(
      'Compare Mean, Median, and K-nearest neighbors in the RMSE/MAE cards and error chart.',
      'RMSE and MAE are calculated only for masked rows whose original target is known to the demonstration.',
    ),
    ProcedureStep(
      'Compare downstream 5-NN prediction error after dropping incomplete rows versus imputing them.',
      'Held-out rows are fixed by row ID; the training-only imputer avoids using their target values.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How does the feature-dependent missingness option select rows?',
      [
        'It masks rows with the largest Feature B values first',
        'It masks rows with the smallest IDs first',
        'It selects exactly one row from each class',
        'It masks rows with the smallest original target first',
      ],
      0,
      'The mask sorts rows by Feature B descending and takes the required number.',
    ),
    Question(
      'What happens to the set of hidden MCAR rows when only the missing percentage changes?',
      [
        'A deterministic seeded shuffle is reused and the mask takes a different prefix',
        'The original dataset is regenerated with new targets',
        'Every row becomes missing',
        'The selected imputation method changes automatically',
      ],
      0,
      'The MCAR option uses a fixed seed to shuffle row IDs, then takes the requested count.',
    ),
    Question(
      'How are mean and median imputations calculated in this lab?',
      [
        'From observed target scores only',
        'From all hidden target scores',
        'From the row IDs',
        'From the held-out prediction errors',
      ],
      0,
      'Only observed target values are used to calculate the mean or median.',
    ),
    Question(
      'How many neighbors does the KNN imputer use?',
      ['Five', 'One', 'Ten', 'All rows'],
      0,
      'The simulation selects up to five nearest observed rows.',
    ),
    Question(
      'How are KNN feature distances calculated?',
      [
        'Euclidean distance after standardizing each feature on observed rows',
        'Raw target-score difference only',
        'Manhattan distance between row IDs',
        'Cosine similarity of class labels',
      ],
      0,
      'Feature means and population standard deviations are estimated from observed rows before measuring distance.',
    ),
    Question(
      'Which rows contribute to imputation RMSE and MAE?',
      [
        'Only the rows whose target values were masked',
        'Only the unmasked rows',
        'Every row in the test partition',
        'Rows selected by their predicted score',
      ],
      0,
      'The original values are known for this experiment, but scoring is limited to intentionally hidden targets.',
    ),
    Question(
      'Why can mean imputation make a distribution look less variable?',
      [
        'Many distinct missing values are replaced by the same central value',
        'It deletes every observed value',
        'It increases the number of unique target scores',
        'It changes the input features',
      ],
      0,
      'Replacing many values with one constant concentrates the completed data near that value.',
    ),
    Question(
      'What does the feature-dependent option demonstrate?',
      [
        'Missingness can depend on observed data and alter which cases remain',
        'All missing data is necessarily MCAR',
        'The target can be inferred perfectly from its row ID',
        'Median imputation always has zero error',
      ],
      0,
      'Selecting missing rows based on Feature B illustrates a non-random, observed-feature-dependent mechanism.',
    ),
    Question(
      'What is compared in the downstream prediction panel?',
      [
        '5-NN score prediction after dropping missing training targets versus after imputing them',
        'Training accuracy versus the number of features',
        'Median versus maximum target scores',
        'The training rows against the mask seed',
      ],
      0,
      'The panel evaluates held-out score prediction using observed-only and imputed training sets.',
    ),
    Question(
      'Where should an imputer be fitted when validating a predictive pipeline?',
      [
        'Only on each fold’s training portion',
        'On the complete dataset before splitting',
        'Only on the final test partition',
        'On validation and training data together',
      ],
      0,
      'Fitting the imputer only on training data prevents leakage from validation or test observations.',
    ),
  ],
  references: [
    Reference(
      'Statistical Analysis with Missing Data',
      'Roderick J. A. Little and Donald B. Rubin (2019), 3rd edition, Wiley.',
    ),
    Reference(
      'Missing Data',
      'Paul D. Allison (2001), Sage University Papers on Quantitative Applications in the Social Sciences.',
    ),
    Reference(
      'Flexible Imputation of Missing Data',
      'Stef van Buuren (2018), 2nd edition, CRC Press.',
    ),
  ],
);
