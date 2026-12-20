import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_11_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml11Simulation();

/// ML-11 — Ensemble Learning.
const Experiment ml11Experiment = Experiment(
  id: 32,
  code: 'ML-11',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-11-ensemble-learning',
  title: 'Ensemble Learning',
  tagline: 'Compare bagging and two boosting strategies',
  level: 'Advanced',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.auto_graph_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFFD18B42)],
  aim: 'Compare Random Forest, AdaBoost, and logistic Gradient Boosting on one shared dataset and held-out split, then inspect how each learner changes its predictions over time.',
  outcomes: [
    'Contrast parallel bootstrap aggregation with sequential boosting',
    'Explain AdaBoost weighted errors and reweighting of training examples',
    'Trace logistic Gradient Boosting residual corrections and learning-rate effects',
  ],
  prerequisites: ['ML-4', 'ML-6', 'ML-7'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Gradient Boosting',
      'Stage-wise additive ensemble fitting each new tree to the negative loss gradient.',
    ),
    GlossaryTerm(
      'Shrinkage',
      'Learning rate scaling each tree\'s contribution to prevent overfitting.',
    ),
    GlossaryTerm(
      'One-Hot Encoding',
      'Converting categorical levels into orthogonal binary indicator columns.',
    ),
    GlossaryTerm(
      'Feature Pipeline',
      'Ordered preprocessing + estimator workflow fitted strictly on training folds.',
    ),
  ],
  theory: [
    TheorySection(
      'Random Forest Bagging',
      'A random forest fits each classification tree to a bootstrap sample drawn with replacement. Its trees vote by averaging their estimated class probabilities. Bootstrap draws and random feature subsets make the individual trees diverse, reducing the variance of a single tree.',
      equation: 'p̂forest(y=1|x) = (1/B) Σᵦ p̂ᵦ(y=1|x)',
      equationCaption:
          'The majority class is selected from the mean tree probability.',
    ),
    TheorySection(
      'AdaBoost',
      'AdaBoost trains weak learners sequentially using a distribution over training examples. A learner with weighted error ε receives vote weight α = ½ ln((1−ε)/ε). The example weights are then increased for mistakes and reduced for correct predictions before normalization.',
      equation: 'αₜ = ½ ln((1−εₜ)/εₜ)',
      equationCaption:
          'A learner at or above chance-level weighted error is not added.',
    ),
    TheorySection(
      'Logistic Gradient Boosting',
      'For binary logistic loss, the model starts with the training-set log-odds and adds shallow regression trees fitted to negative gradients y−p. The learning rate scales each tree correction. Smaller rates make gentler updates and generally need more learners.',
      equation: 'F₀ = log((n₁+0.5)/(n₀+0.5)),   Fₘ = Fₘ₋₁ + ηhₘ(x)',
      equationCaption: 'The probability estimate is sigmoid(Fₘ); hₘ fits current residuals y−p.',
    ),
    TheorySection(
      'Compare on Held-Out Data',
      'All three methods use the same seeded dataset, stratified training/test split, and step control. Training accuracy measures fit to the examples used to learn; held-out accuracy estimates performance on unused data. A result from one generated split is not a universal ranking of the algorithms.',
      equation: 'Accuracy = correctly classified examples / evaluated examples',
      equationCaption: 'The comparison chart displays held-out test error as learners are added.',
    ),
  ],
  preTest: [
    Question(
      'What distinguishes boosting from bagging?',
      [
        'Boosting builds learners sequentially; bagging fits learners on resampled data',
        'Boosting requires no training examples',
        'Bagging always uses one decision stump',
        'They are identical procedures with different names',
      ],
      0,
      'Boosting learners depend on earlier errors or residuals, while bagging combines models trained on bootstrap samples.',
    ),
    Question(
      'How does the random forest combine tree probabilities?',
      [
        'By averaging their class-1 probabilities',
        'By selecting the tree with the most leaves',
        'By summing the feature values',
        'By using only the first tree',
      ],
      0,
      'The forest averages individual tree probabilities and predicts from the result.',
    ),
    Question(
      'Which training examples receive greater relative weight after an AdaBoost learner?',
      [
        'Examples the learner classified incorrectly',
        'Every example in the held-out test set',
        'Only examples with the lowest feature value',
        'No examples; AdaBoost weights are fixed',
      ],
      0,
      'AdaBoost emphasizes misclassified examples in the next weak-learner fit.',
    ),
    Question(
      'What target does logistic Gradient Boosting fit at each step?',
      [
        'The negative gradient y−p of the logistic loss',
        'The example ID',
        'The tree depth',
        'The held-out accuracy',
      ],
      0,
      'For binary logistic loss, the negative gradient is the residual y minus current probability.',
    ),
    Question(
      'What is the effect of lowering the boosting learning rate?',
      [
        'Each tree makes a smaller correction and more learners may be needed',
        'Each tree becomes a random forest',
        'The test set is added to training',
        'The initial probability is always one',
      ],
      0,
      'A smaller shrinkage rate scales down each update and often calls for a larger ensemble.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose a dataset shape and inspect the shared training/held-out split and all three accuracy results.',
      'The models use the same seeded points and stratified split so their results are comparable.',
    ),
    ProcedureStep(
      'Move the learner-step control from zero upward and compare the evolving decision boundaries.',
      'Step zero shows each method’s baseline; later steps include more learners.',
    ),
    ProcedureStep(
      'Inspect the selected Random Forest tree and its votes for a held-out sample.',
      'Each tree uses a bootstrap draw; its probability contributes to the forest average.',
    ),
    ProcedureStep(
      'Review AdaBoost’s chosen stump, weighted error, vote weight, and highest example weights.',
      'Misclassified examples gain relative weight before the next weak learner.',
    ),
    ProcedureStep(
      'Adjust depth, learning rate, and dataset noise, then review the gradient residual and held-out error chart.',
      'The regression trees fit training residuals only; the held-out sample is used for evaluation and visualization.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How are the Random Forest trees trained in this lab?',
      [
        'Each tree uses a bootstrap sample and a randomized feature candidate',
        'Every tree is fitted only to the held-out examples',
        'All trees use different labels',
        'One tree is trained repeatedly without resampling',
      ],
      0,
      'The forest draws training samples with replacement and uses randomized feature subsets at split nodes.',
    ),
    Question(
      'What does an out-of-bag training example mean for one forest tree?',
      [
        'It was not selected in that tree’s bootstrap sample',
        'It was misclassified by every tree',
        'It has no label',
        'It belongs to the test split',
      ],
      0,
      'Bootstrap samples omit some training points, which can be evaluated out of bag.',
    ),
    Question(
      'What happens if AdaBoost’s best stump has weighted error at least 50%?',
      [
        'The lab stops adding AdaBoost learners',
        'The stump receives an infinite vote weight',
        'All sample weights become zero',
        'The random forest is disabled',
      ],
      0,
      'A chance-level or worse stump is not added because it cannot reliably improve the ensemble.',
    ),
    Question(
      'How does AdaBoost calculate a weak learner’s vote weight?',
      [
        'α = ½ ln((1−ε)/ε)',
        'α = ε / number of features',
        'α = tree depth × sample count',
        'α = held-out accuracy − 1',
      ],
      0,
      'The logarithmic weight gives more influence to learners with lower weighted error.',
    ),
    Question(
      'What is the starting score for the logistic Gradient Boosting model?',
      [
        'A smoothed training-set log-odds',
        'The maximum feature value',
        'The first residual tree prediction',
        'The test-set majority probability',
      ],
      0,
      'The initial logit is log((positive count + 0.5)/(negative count + 0.5)).',
    ),
    Question(
      'How are the gradient tree’s training targets formed?',
      [
        'Label minus the current predicted probability',
        'Predicted probability minus the learner count',
        'The class label multiplied by tree depth',
        'The test error for the previous step',
      ],
      0,
      'The simulation fits regression trees to the negative logistic-loss gradient y−p.',
    ),
    Question(
      'What does the learning rate multiply in Gradient Boosting?',
      [
        'Each new regression tree’s contribution to the score',
        'The number of held-out test samples',
        'The class label',
        'The forest bootstrap sample size',
      ],
      0,
      'The learning rate shrinks each residual-tree correction added to the current logit.',
    ),
    Question(
      'Why do all three methods use the same held-out split?',
      [
        'To make their evaluation comparable on the same unused examples',
        'To allow test labels to train each tree',
        'To force all three accuracies to match',
        'To remove the need for randomization',
      ],
      0,
      'A shared held-out split makes method comparisons fairer while keeping those examples out of fitting.',
    ),
    Question(
      'What does the negative-gradient residual chart show?',
      [
        'One held-out example’s y−p value as gradient learners are added',
        'The feature importance of the random forest',
        'The bootstrap indices for each tree',
        'The weighted stump threshold by feature',
      ],
      0,
      'The chart tracks the held-out example residual over steps; fitting uses training residuals.',
    ),
    Question(
      'Is the best method at one learner step guaranteed to win on every dataset?',
      [
        'No; the displayed ranking is specific to the generated split',
        'Yes; Random Forest always wins',
        'Yes; Gradient Boosting always wins',
        'Yes; all three models must tie',
      ],
      0,
      'Ensemble performance depends on the data, parameters, and split; a single generated result is not universal.',
    ),
  ],
  references: [
    Reference(
      'Greedy Function Approximation: A Gradient Boosting Machine',
      'Jerome H. Friedman (2001), The Annals of Statistics, 29(5), 1189–1232.',
    ),
    Reference(
      'A Decision-Theoretic Generalization of On-Line Learning and an Application to Boosting',
      'Yoav Freund and Robert E. Schapire (1997), Journal of Computer and System Sciences, 55(1), 119–139.',
    ),
    Reference(
      'Random Forests',
      'Leo Breiman (2001), Machine Learning, 45, 5–32.',
    ),
  ],
);
