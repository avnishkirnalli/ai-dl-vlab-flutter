import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_2_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment experiment) =>
    const Dl2Simulation();

const Experiment dl4Experiment = Experiment(
  id: 34,
  code: 'DL-2',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-4-overfitting-and-regularization',
  title: 'Overfitting and Regularization',
  tagline: 'Tame polynomial variance with L1 and L2 penalties',
  level: 'Intermediate',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.tune_rounded,
  gradient: [Color(0xFFAD1457), Color(0xFF6B0000)],
  aim: 'Fit degree 1-10 polynomials on noisy sine data to diagnose underfitting vs overfitting and test L1/L2 weight penalties.',
  outcomes: [
    'Diagnose underfitting vs overfitting from diverging train and validation loss curves',
    'Apply L1 vs L2 regularization penalties across high-degree polynomials',
    'Tune regularization strength lambda to minimize validation error',
  ],
  prerequisites: ['ML-4', 'SC-4'],
  unlocks: ['DL-3', 'DL-4'],
  theory: [
    TheorySection(
      'Polynomial model complexity',
      'A degree-d polynomial uses powers of the input up to d. Higher degree increases flexibility, but can also fit accidental noise instead of the underlying signal.',
      equation: 'ŷ(x) = w₀ + w₁x + w₂x² + ⋯ + w_d xᵈ',
      equationCaption: 'Polynomial prediction',
      diagramId: 'dl2-fig1',
    ),
    TheorySection(
      'Training and validation error',
      'Training loss measures fit on examples used to estimate weights. Validation loss measures performance on held-out examples and helps reveal whether the model generalizes.',
      equation: 'MSE = (1/n) Σᵢ (ŷᵢ − yᵢ)²',
      equationCaption: 'Mean squared error',
    ),
    TheorySection(
      'L1 and L2 regularization',
      'Regularization adds a cost for large non-bias weights. L1 can drive weights toward zero; L2 smoothly discourages large coefficients.',
      equation: 'J = MSE + λΣⱼ₌₁ᵈ|wⱼ|  (L1)   or   J = MSE + λΣⱼ₌₁ᵈwⱼ²  (L2)',
      equationCaption: 'The intercept w₀ is not penalized',
    ),
    TheorySection(
      'Bias-variance trade-off',
      'A simple model may have high bias and underfit. A very flexible model may have high variance and overfit. Validation loss and regularization help find a useful balance.',
      equation: '∂J/∂wⱼ = ∂MSE/∂wⱼ + λ sign(wⱼ)  (L1)',
      equationCaption:
          'L1 adds a subgradient to each non-intercept coefficient',
    ),
  ],
  glossary: [
    GlossaryTerm(
      'Overfitting',
      'Fitting training noise closely, producing low training loss but high validation loss.',
    ),
    GlossaryTerm(
      'Underfitting',
      'Excessive model simplicity failing to capture the underlying signal.',
    ),
    GlossaryTerm(
      'L1 / L2 Regularization',
      'Loss penalties lambda*sum|w_i| or lambda*sum(w_i^2) constraining weight magnitude.',
    ),
    GlossaryTerm(
      'Bias-Variance Trade-off',
      'Balance between error from simplifying assumptions and sensitivity to training noise.',
    ),
  ],
  preTest: [
    Question(
      'What is the effect of increasing a polynomial model’s degree?',
      [
        'It can represent more complex curves',
        'It always removes all error',
        'It reduces the number of weights',
        'It prevents overfitting',
      ],
      0,
      'A higher-degree polynomial has more terms and can fit more complex patterns.',
    ),
    Question(
      'What does validation data represent?',
      [
        'Held-out examples used to assess generalization',
        'Examples used only to set the learning rate',
        'The model coefficients',
        'The training loss penalty',
      ],
      0,
      'Validation examples are held apart from fitting and help assess performance on unseen data.',
    ),
    Question(
      'Which pattern can indicate overfitting?',
      [
        'Training loss falls while validation loss rises',
        'Both losses are exactly zero',
        'Model degree is one',
        'Training loss is not measured',
      ],
      0,
      'A growing gap between training and validation performance can indicate overfitting.',
    ),
    Question(
      'What does a regularization strength λ control?',
      [
        'The contribution of the weight penalty',
        'The number of validation examples',
        'The input range',
        'The optimizer type',
      ],
      0,
      'Lambda scales the regularization penalty added to the data loss.',
    ),
    Question(
      'Which weights are penalized in this simulation?',
      [
        'Non-intercept polynomial coefficients',
        'Only the intercept',
        'The validation labels',
        'The input values',
      ],
      0,
      'The website excludes the bias/intercept weight from its L1 and L2 penalty.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose model complexity',
      'Set the polynomial degree and observe the fixed training and validation samples.',
    ),
    ProcedureStep(
      'Train the unregularized model',
      'Run Training and follow the fitted curve and the two loss curves.',
    ),
    ProcedureStep(
      'Inspect generalization',
      'Compare training and validation loss and note any evidence of underfitting or overfitting.',
    ),
    ProcedureStep(
      'Apply L1 or L2 regularization',
      'Select a penalty and adjust lambda; the weights and training history reset when settings change.',
    ),
    ProcedureStep(
      'Compare the fit',
      'Run again and compare the learned curve, losses, and model behavior across settings.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'A polynomial of degree d contains which highest power?',
      ['xᵈ', 'xᵈ⁺¹', 'x⁰ only', '1/xᵈ'],
      0,
      'Degree d includes polynomial terms through x raised to d.',
    ),
    Question(
      'Why hold out validation examples?',
      [
        'To estimate performance beyond the training set',
        'To increase the training loss',
        'To make all weights zero',
        'To choose the polynomial intercept',
      ],
      0,
      'Held-out examples give a separate estimate of how the fitted model generalizes.',
    ),
    Question(
      'What does a high training loss and high validation loss often suggest?',
      [
        'Underfitting',
        'Perfect generalization',
        'Data leakage',
        'A zero learning rate only',
      ],
      0,
      'A model that fits neither set well may be too simple or inadequately trained.',
    ),
    Question(
      'What does low training loss with much higher validation loss suggest?',
      [
        'Possible overfitting',
        'Guaranteed underfitting',
        'A perfect model',
        'A missing intercept',
      ],
      0,
      'The model fits training examples but performs poorly on held-out data.',
    ),
    Question(
      'Which L1 penalty is applied to a coefficient w?',
      ['λ|w|', 'λw²', 'λ/w', 'w + λ'],
      0,
      'L1 regularization adds lambda times the absolute coefficient value.',
    ),
    Question(
      'Which L2 penalty is applied to a coefficient w?',
      ['λw²', 'λ|w|', 'λ/w²', 'w − λ'],
      0,
      'L2 regularization adds lambda times the squared coefficient.',
    ),
    Question(
      'Why is the intercept excluded from the penalty in this lab?',
      [
        'The source objective penalizes only non-bias weights',
        'The intercept is a validation point',
        'It has no gradient',
        'It must equal lambda',
      ],
      0,
      'The implementation applies the penalty to weights starting at index one, leaving the intercept unpenalized.',
    ),
    Question(
      'How does increasing λ generally affect coefficient magnitudes?',
      [
        'It applies stronger pressure to shrink them',
        'It increases polynomial degree',
        'It adds more observations',
        'It changes the validation split',
      ],
      0,
      'A larger lambda increases the cost of large non-bias coefficients.',
    ),
    Question(
      'What can L1 regularization do that encourages sparse models?',
      [
        'Drive some coefficients to zero',
        'Add extra input features',
        'Make all validation loss vanish',
        'Guarantee a degree-one fit',
      ],
      0,
      'The absolute-value penalty can set coefficients exactly or nearly to zero.',
    ),
    Question(
      'Which metric should be considered alongside training loss when evaluating generalization?',
      [
        'Validation loss',
        'Number of slider controls',
        'Canvas size',
        'Initial weight count only',
      ],
      0,
      'Validation loss measures performance on held-out examples rather than only the fit data.',
    ),
  ],
  references: [
    Reference(
      'The Elements of Statistical Learning',
      'Hastie, Tibshirani, and Friedman (2009), Chapters 3 and 7.',
    ),
    Reference(
      'Regularization and variable selection via the elastic net',
      'Zou, H. and Hastie, T. (2005). Journal of the Royal Statistical Society: Series B.',
    ),
    Reference(
      'Deep Learning',
      'Goodfellow, I., Bengio, Y., and Courville, A. (2016), Chapter 7. MIT Press.',
    ),
  ],
);
