import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_8_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St8Simulation();

/// ST-8 — Independent experiment unit.
const Experiment st8Experiment = Experiment(
  id: 14,
  code: 'ST-8',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-8-time-series-analysis-and-forecasting',
  title: 'Time Series Analysis and Forecasting',
  tagline: 'Decompose series, test stationarity, and fit ARIMA',
  level: 'Advanced',
  topic: 'Statistics',
  minutes: 30,
  icon: Icons.show_chart_rounded,
  gradient: [Color(0xFF0097A7), Color(0xFF006064)],
  aim: 'Decompose time series, test unit-root stationarity with ADF, inspect ACF/PACF correlograms, and fit ARIMA(p,d,q) forecasts with prediction intervals.',
  outcomes: [
    'Separate trend, seasonal, and remainder components (additive vs multiplicative)',
    'Interpret ADF p-values and ACF/PACF lags to select (p, d, q)',
    'Generate multi-step ARIMA forecasts with 80%/95% prediction intervals',
  ],
  prerequisites: ['MA-3', 'ST-2'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Stationarity', 'Property of a series whose mean, variance, and autocovariance remain constant over time.'),
    GlossaryTerm('ADF Test', 'Augmented Dickey-Fuller hypothesis test checking whether a unit root is present.'),
    GlossaryTerm('ACF / PACF', 'Autocorrelation and Partial Autocorrelation functions identifying MA(q) and AR(p) orders.'),
    GlossaryTerm('ARIMA(p,d,q)', 'Autoregressive Integrated Moving Average model combining d differences with p AR and q MA lags.'),
  ],
  theory: [
    TheorySection(
      'Classical Time Series Decomposition',
      'A time series can be split into three components: a smooth long-term Trend (T_t), a repeating Seasonal cycle (S_t) of period m, and an irregular Remainder (R_t). Additive decomposition suits roughly constant seasonal swings, while multiplicative decomposition suits swings that grow proportionally with the level of the series.',
      equation: 'Additive:  y_t = T_t + S_t + R_t\nMultiplicative:  y_t = T_t * S_t * R_t  (requires y_t > 0)',
      equationCaption: 'Centered moving averages isolate the trend before averaging seasonal deviations by phase.',
      diagramId: 'st8-fig29',
    ),
    TheorySection(
      'Stationarity & the Augmented Dickey-Fuller (ADF) Test',
      'Most classical forecasting models require a stationary series whose mean and variance do not drift over time. The ADF test regresses the first difference Delta y_t on y_{t-1} and lagged differences, testing the null hypothesis of a unit root (gamma = 0). A test statistic more negative than the 5% critical value provides evidence against a unit root.',
      equation: 'Delta y_t = alpha + beta*t + gamma*y_{t-1} + sum(delta_j * Delta y_{t-j}) + epsilon_t',
      equationCaption: 'When ADF fails to reject, apply differencing (d = 1 or d = 2) and re-check.',
    ),
    TheorySection(
      'Reading ACF and PACF Correlograms',
      'The Autocorrelation Function (ACF) measures correlation between y_t and y_{t-k}, while the Partial Autocorrelation Function (PACF) isolates the direct correlation at lag k after removing intermediate lags via Durbin-Levinson recursion. Bars extending beyond +/-1.96 / sqrt(n) are statistically significant at roughly the 5% level.',
      equation: '95% white-noise band:  +/- 1.96 / sqrt(n)',
      equationCaption: 'AR(p) processes cut off sharply in PACF; MA(q) processes cut off sharply in ACF.',
    ),
    TheorySection(
      'ARIMA(p, d, q) & Prediction Intervals',
      'ARIMA combines d orders of differencing (I) with p autoregressive lags (AR) and q moving-average error lags (MA). Parameters are estimated via Conditional Sum of Squares (CSS) using a Nelder-Mead optimizer with tanh-reflection constraints guaranteeing stationarity and invertibility. Forecast uncertainty grows with horizon h through cumulative MA(infinity) impulse weights psi_j.',
      equation: 'SE(h) = sqrt(sigma^2 * sum_{j=0}^{h-1} psi_j^2)\nPI(h) = y_hat(h) +/- z * SE(h)   (z = 1.28 for 80%, 1.96 for 95%)',
      equationCaption: 'AIC balances goodness of fit against model complexity (number of estimated parameters).',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start on the Combined preset (trend + seasonal + noise) with d = 1 and inspect the Forecast chart.',
      'Note how the 95% prediction interval widens smoothly as forecast horizon h increases.',
    ),
    ProcedureStep(
      'Switch to Random Walk and test ADF with d = 0 vs d = 1.',
      'Observe ADF failing to reject the unit-root null at d = 0, then rejecting cleanly after first differencing (d = 1).',
    ),
    ProcedureStep(
      'Switch to AR(1), adjust phi to 0.70, and inspect the ACF and PACF correlograms at d = 0.',
      'ACF decays gradually while PACF shows a single dominant spike at lag 1.',
    ),
    ProcedureStep(
      'Compare Additive vs Multiplicative decomposition on the Combined preset.',
      'Check the checkbox to fit ARIMA on the seasonally adjusted series and watch AIC and residual variance change.',
    ),
    ProcedureStep(
      'Vary (p, d, q) orders and toggle 80% vs 95% PI to inspect the Forecast Table.',
      'Lower AIC generally indicates a better parsimonious balance between fit and parameter count.',
    ),
  ],
  preTest: [
    Question(
      'Which property defines a weakly stationary time series?',
      ['Always increasing over time', 'Constant mean, constant variance, and lag-only autocovariance', 'Strictly periodic sine wave', 'Zero noise variance'],
      1,
      'Stationarity means the distribution\'s first two moments and autocovariance structure do not shift over time.',
    ),
    Question(
      'When is multiplicative decomposition NOT valid?',
      ['When the series has a linear trend', 'When the series contains zero or negative values', 'When period m = 12', 'When noise is Gaussian'],
      1,
      'Multiplicative ratios y_t / T_t require strictly positive observations.',
    ),
    Question(
      'What is the null hypothesis of the Augmented Dickey-Fuller (ADF) test?',
      ['The series is white noise', 'A unit root is present (non-stationary)', 'Seasonal period equals 12', 'Forecast error is zero'],
      1,
      'Rejecting H0 in ADF provides evidence against a unit root.',
    ),
    Question(
      'In ARIMA(p, d, q), what does the parameter d specify?',
      ['Number of AR lags', 'Order of differencing', 'Number of MA lags', 'Forecast horizon'],
      1,
      'd is the integration/differencing order applied to achieve stationarity.',
    ),
    Question(
      'What is the approximate 95% white-noise significance band on an ACF/PACF plot of length n?',
      ['+/- 1 / n', '+/- 1.96 / sqrt(n)', '+/- 3 / n', '+/- 0.5'],
      1,
      'Under white noise, sample autocorrelations have standard error ≈ 1 / sqrt(n).',
    ),
  ],
  postTest: [
    Question(
      'Which correlogram signature typically indicates a pure AR(1) process with positive phi?',
      ['ACF decays exponentially and PACF cuts off sharply after lag 1', 'ACF cuts off after lag 1 and PACF decays', 'Both are zero at lag 1', 'Both alternate identically'],
      0,
      'An AR(p) process has a sharp PACF cutoff at lag p and a geometrically decaying ACF.',
    ),
    Question(
      'What happens to the ACF and ADF test of a Random Walk after applying first differencing (d = 1)?',
      ['It becomes non-stationary', 'It reduces to stationary white noise so ADF typically rejects H0', 'Seasonal spikes double', 'Its length increases by 1'],
      1,
      'Since y_t - y_{t-1} = e_t, first differencing removes the unit root.',
    ),
    Question(
      'Which critical value is used to compute an 80% Gaussian prediction interval?',
      ['1.00', '1.28', '1.65', '1.96'],
      1,
      'The 80% two-sided normal quantile is z ≈ 1.2816 (vs 1.9600 for 95%).',
    ),
    Question(
      'How do ARIMA prediction intervals behave as forecast horizon h increases for d >= 1?',
      ['They shrink to zero', 'They remain constant forever', 'They widen because cumulative squared impulse weights grow', 'They become negative'],
      2,
      'Integrated models accumulate forecast error variance with every step ahead.',
    ),
    Question(
      'In the CSS optimizer, why are reflection parameters mapped through 0.98 * tanh(raw)?',
      ['To speed up CSV parsing', 'To enforce stationarity of AR and invertibility of MA polynomials', 'To force all coefficients to be positive', 'To remove the intercept'],
      1,
      'Keeping Durbin-Levinson reflection coefficients inside (-1, 1) guarantees roots stay outside the unit circle.',
    ),
    Question(
      'Which algorithm converts sample ACF values into PACF values in this simulator?',
      ['Box-Muller transform', 'Durbin-Levinson recursion', 'Kruskal\'s algorithm', 'Gradient descent'],
      1,
      'Durbin-Levinson recursion computes partial autocorrelations cleanly from the ACF sequence.',
    ),
    Question(
      'What does the additive decomposition formula state?',
      ['y_t = T_t + S_t + R_t', 'y_t = T_t * S_t * R_t', 'y_t = T_t / S_t', 'y_t = S_t - R_t'],
      0,
      'Additive decomposition expresses each observation as the sum of trend, seasonal, and remainder parts.',
    ),
    Question(
      'When comparing two candidate ARIMA models on the same series, which AIC value is preferred?',
      ['The higher AIC', 'The lower AIC', 'AIC equal to zero', 'AIC does not measure fit'],
      1,
      'Lower AIC indicates a better trade-off between residual fit and parameter parsimony.',
    ),
    Question(
      'For the "constant" deterministic specification, what is the approximate 5% ADF critical value?',
      ['-1.95', '-2.86', '-3.41', '-0.50'],
      1,
      'The asymptotic MacKinnon 5% critical value with a constant is approximately -2.86.',
    ),
    Question(
      'Why does including a constant term in an ARIMA model with d = 1 change the long-term forecast?',
      ['It introduces a linear drift (slope) into the forecasts', 'It sets all forecasts to zero', 'It removes differencing', 'It disables MA lags'],
      0,
      'A non-zero mean in the first-differenced series accumulates into a linear drift when integrated back.',
    ),
  ],
  references: [
    Reference(
      'Forecasting: Principles and Practice (3rd ed.)',
      'Rob J. Hyndman & George Athanasopoulos (2021) — OTexts',
    ),
    Reference(
      'Time Series Analysis: Forecasting and Control (5th ed.)',
      'George E. P. Box, Gwilym M. Jenkins, Gregory C. Reinsel, Greta M. Ljung (2015) — Wiley',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-8 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
