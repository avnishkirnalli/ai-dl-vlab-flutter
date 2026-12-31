import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_9_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St9Simulation();

/// ST-9 — Independent experiment unit.
/// Aligned to website `st9` (Linear and Multiple Linear Regression).
const Experiment st9Experiment = Experiment(
  id: 15,
  code: 'ST-9',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-9-multivariate-covariance-and-maximum-likelihood-estimation',
  title: 'Linear and Multiple Linear Regression',
  tagline: 'Fit OLS lines, compare R² / Adj. R², and diagnose residuals',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.scatter_plot_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'To fit simple and multiple linear regression models by ordinary least squares (OLS), interpret coefficients, evaluate R² and Adjusted R², and diagnose model assumptions using residual plots.',
  outcomes: [
    'Formulate simple and multiple linear regression models and explain the meaning of the intercept and partial slope coefficients.',
    'Compute OLS estimates using summary statistics in 1D and the normal equations β̂ = (XᵀX)⁻¹Xᵀy in multiple dimensions.',
    'Decompose total variance (SST = SSR + SSE) and compute R², Adjusted R², and RMSE.',
    'Use residual plots to check linearity, homoscedasticity, and influential outliers.',
    'Explain multicollinearity (VIF) and why correlation does not imply causation.',
  ],
  prerequisites: ['MA-1', 'ST-3'],
  unlocks: ['ML-10'],
  glossary: [
    GlossaryTerm('Ordinary Least Squares (OLS)', 'Estimation method minimizing the sum of squared vertical residuals SSE = Σ(yᵢ − ŷᵢ)².') ,
    GlossaryTerm('Residual (eᵢ)', 'Difference between observed and predicted response: eᵢ = yᵢ − ŷᵢ.'),
    GlossaryTerm('Coefficient of Determination (R²)', 'Fraction of total variance in y explained by the fitted model: 1 − SSE / SST.'),
    GlossaryTerm('VIF', 'Variance Inflation Factor 1 / (1 − ρ²), measuring multicollinearity between predictors.'),
  ],
  theory: [
    TheorySection(
      '1. Simple linear regression and Ordinary Least Squares (OLS)',
      'Simple linear regression models a continuous response y as a linear function of one predictor x plus random noise ε: yᵢ = β₀ + β₁xᵢ + εᵢ.\n\nOLS chooses β̂₀ and β̂₁ to minimise the sum of squared vertical residuals SSE = Σ (yᵢ − ŷᵢ)². The fitted line always passes through the centroid (x̄, ȳ), and the residuals eᵢ = yᵢ − ŷᵢ always sum to zero when an intercept is included.',
      equation: 'β̂₁ = Σ (xᵢ − x̄)(yᵢ − ȳ) / Σ (xᵢ − x̄)²  =  r · (s_y / s_x),   β̂₀ = ȳ − β̂₁ x̄',
      diagramId: 'st9-fig1',
    ),
    TheorySection(
      '2. Multiple linear regression and the normal equations',
      'With p predictors, y = Xβ + ε, where X is the n × (p + 1) design matrix (first column all 1s for the intercept). Each coefficient βⱼ represents the expected change in y for a one-unit increase in xⱼ holding all other predictors constant.\n\nIf two predictors are nearly collinear (high correlation between x₁ and x₂), XᵀX becomes ill-conditioned and individual coefficient estimates have huge standard errors (high Variance Inflation Factor, VIF).',
      equation: '(XᵀX) β̂ = Xᵀy   ⇒   β̂ = (XᵀX)⁻¹ Xᵀy',
      equationCaption: 'Closed-form OLS solution when XᵀX is invertible.',
    ),
    TheorySection(
      '3. Goodness of fit: R², Adjusted R², and RMSE',
      'Total variation around the mean splits into explained variation and residual variation: SST = SSR + SSE.\n\n• R² = 1 − SSE / SST — fraction of variance in y explained by the model (0 to 1).\n• Adjusted R² = 1 − [(1 − R²)(n − 1) / (n − p − 1)] — penalises adding unhelpful predictors; can decrease if a useless variable is added.\n• RMSE = √(SSE / n) or √(SSE / (n − p − 1)) — typical prediction error in the units of y.',
      equation: 'SST = SSR + SSE,   R² = 1 − SSE / SST',
    ),
    TheorySection(
      '4. Residual diagnostics and assumptions',
      'OLS inference relies on four core assumptions (LINE): Linearity, Independence of errors, Normality of errors (for t/F-tests and intervals), and Equal variance (homoscedasticity).\n\nPlotting residuals eᵢ against fitted values ŷᵢ reveals violations immediately: random scatter around 0 supports the model; a U-shape indicates non-linearity; a widening funnel indicates heteroscedasticity.',
    ),
    TheorySection(
      'Assumptions and limitations',
      '• OLS is sensitive to high-leverage outliers because squaring residuals amplifies large errors.\n• Adding more predictors always increases R² on training data, even for pure noise; use Adjusted R² or cross-validation (ML-1).\n• Extrapolating far outside the observed predictor range is unreliable.',
    ),
    TheorySection(
      'Applications',
      '• House-price, salary, and demand modelling from multiple numerical features.\n• Estimating treatment and covariate effects in economics, medicine, and A/B experiments (ST-7).\n• Baseline benchmark before regularised regression or logistic regression (ML-8).',
    ),
    TheorySection(
      'Worked example',
      'Data: (x, y) = {(1, 3), (2, 5), (3, 7), (4, 9)}. Means: x̄ = 2.5, ȳ = 6.0.\nΣ(xᵢ − x̄)(yᵢ − ȳ) = 10.0 and Σ(xᵢ − x̄)² = 5.0, so β̂₁ = 2.0 and β̂₀ = 1.0 (ŷ = 1 + 2x, SSE = 0, R² = 1.00).\n\nIf y = [3, 5, 6, 10], then β̂₁ = 11.0 / 5.0 = 2.2, β̂₀ = 6.0 − 2.2(2.5) = 0.5, ŷ = [2.7, 4.9, 7.1, 9.3], SSE = 1.80, SST = 26.0, and R² = 1 − 1.80 / 26.0 = 0.931.',
      equation: 'ŷ = 0.5 + 2.2x,   R² = 0.931',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start in "Simple (1 Predictor)" mode with the "Linear" preset.',
      'Inspect the fitted OLS line, vertical residual dashes, R², SSE, and RMSE.',
    ),
    ProcedureStep(
      'Tap anywhere inside the scatter plot to add a new data point.',
      'Watch how the OLS slope, intercept, and residual plot update immediately.',
    ),
    ProcedureStep(
      'Enable "Manual slope / intercept mode" and drag β₀ and β₁.',
      'Verify that moving away from the exact OLS values increases SSE and lowers R².',
    ),
    ProcedureStep(
      'Switch to the "Outlier" and "Curved" presets.',
      'Compare how a high-leverage outlier pulls the line and how curvature creates a U-shape in the residual plot.',
    ),
    ProcedureStep(
      'Switch to "Multiple (2 Predictors)" mode and increase Collinearity ρ(x₁, x₂) toward 0.95.',
      'Observe VIF climbing above 5 and read the multicollinearity warning banner.',
    ),
  ],
  preTest: [
    Question(
      'What does Ordinary Least Squares (OLS) minimise?',
      [
        'The sum of absolute residuals',
        'The sum of squared vertical residuals',
        'The maximum residual',
        'The number of predictors',
      ],
      1,
      'OLS minimises SSE = Σ (yᵢ − ŷᵢ)².',
    ),
    Question(
      'In ŷ = β₀ + β₁x, what is β₀?',
      [
        'The slope',
        'The intercept when x = 0',
        'The correlation r',
        'The residual',
      ],
      1,
      'β₀ is the predicted value of y when x = 0.',
    ),
    Question(
      'A residual eᵢ is defined as',
      ['ŷᵢ − yᵢ', 'yᵢ − ŷᵢ', 'yᵢ / ŷᵢ', 'xᵢ − x̄'],
      1,
      'Residual = observed minus predicted: eᵢ = yᵢ − ŷᵢ.',
    ),
    Question(
      'What range of values can R² take on training data with an intercept?',
      ['−1 to 1', '0 to 1', '0 to ∞', '−∞ to 0'],
      1,
      'R² = 1 − SSE/SST lies between 0 and 1.',
    ),
    Question(
      'Every OLS regression line with an intercept passes through which point?',
      ['(0, 0)', '(1, 1)', '(x̄, ȳ)', '(max x, max y)'],
      2,
      'Because β̂₀ = ȳ − β̂₁x̄, the line passes through (x̄, ȳ).',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'Which matrix formula gives the OLS estimate in multiple linear regression?',
      ['(XᵀX)⁻¹ Xᵀy', '(Xᵀy)⁻¹ XᵀX', 'XᵀX y', '(XXᵀ)⁻¹ y'],
      0,
      'Solving the normal equations (XᵀX)β̂ = Xᵀy gives β̂ = (XᵀX)⁻¹Xᵀy.',
    ),
    Question(
      'In multiple regression y = β₀ + β₁x₁ + β₂x₂, β₁ measures the change in y per unit change in x₁ when',
      [
        'x₂ also increases by 1',
        'x₂ is held constant',
        'x₂ is set to 0',
        'noise is infinite',
      ],
      1,
      'Partial regression coefficients measure the effect of one predictor holding the others fixed.',
    ),
    Question(
      'Total variation SST decomposes into',
      ['SSR × SSE', 'SSR − SSE', 'SSR + SSE', 'SSE / SSR'],
      2,
      'SST = SSR + SSE (explained sum of squares plus residual sum of squares).',
    ),
    Question(
      'A random scatter around 0 in a residual-vs-fitted plot supports',
      [
        'linearity and constant variance',
        'severe non-linearity',
        'strong multicollinearity',
        'a missing intercept',
      ],
      0,
      'No pattern and even spread around 0 indicate linearity and homoscedasticity.',
    ),
    Question(
      'Why is Adjusted R² preferred over R² when comparing models with different numbers of predictors?',
      [
        'R² always decreases when predictors are added',
        'Adjusted R² penalises adding predictors that do not improve fit enough',
        'Adjusted R² ignores SSE',
        'R² can exceed 1',
      ],
      1,
      'Ordinary R² never decreases when adding variables; Adjusted R² adjusts for degrees of freedom n − p − 1.',
    ),
    Question(
      'A widening funnel shape in a residual-vs-fitted plot indicates',
      ['homoscedasticity', 'heteroscedasticity', 'zero correlation', 'perfect fit'],
      1,
      'Variance of residuals growing with fitted values is heteroscedasticity.',
    ),
    Question(
      'High multicollinearity between x₁ and x₂ causes',
      [
        'R² to become negative',
        'large standard errors and unstable coefficient estimates',
        'residuals to no longer sum to zero',
        'OLS to require no matrix inverse',
      ],
      1,
      'Near-collinear predictors make XᵀX ill-conditioned, inflating VIF and coefficient variance.',
    ),
    Question(
      'Given x̄ = 2.5, ȳ = 6.0, Σ(xᵢ − x̄)(yᵢ − ȳ) = 11.0, and Σ(xᵢ − x̄)² = 5.0, what is the OLS line?',
      ['ŷ = 0.5 + 2.2x', 'ŷ = 1.0 + 2.0x', 'ŷ = 2.2 + 0.5x', 'ŷ = 0.5 + 1.8x'],
      0,
      'β̂₁ = 11.0 / 5.0 = 2.2; β̂₀ = 6.0 − 2.2(2.5) = 0.5.',
    ),
    Question(
      'If SST = 26.0 and SSE = 1.80, what is R²?',
      ['0.069', '0.850', '0.931', '0.960'],
      2,
      'R² = 1 − 1.80 / 26.0 = 0.9308 ≈ 0.931.',
    ),
    Question(
      'If two predictors have correlation ρ = 0.90, what is the Variance Inflation Factor VIF = 1 / (1 − ρ²)?',
      ['1.11', '2.50', '5.26', '10.00'],
      2,
      '1 / (1 − 0.81) = 1 / 0.19 ≈ 5.26.',
    ),
  ],
  references: [
    Reference(
      'Leemis, L. M., & McQueston, J. T. (2008). Univariate distribution relationships.',
      'The American Statistician, 62(1), 45–53.',
    ),
    Reference(
      'Fischer, H. (2011). A History of the Central Limit Theorem.',
      'Springer.',
    ),
    Reference(
      'Cohen, J. (1992). A power primer.',
      'Psychological Bulletin, 112(1), 155–159.',
    ),
    Reference(
      'Hochreiter, S., & Schmidhuber, J. (1997). Long short-term memory.',
      'Neural Computation, 9(8), 1735–1780.',
    ),
  ],
);
