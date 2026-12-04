import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-8 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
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
  unlocks: ['DL-7'],
  glossary: [
    GlossaryTerm('Stationarity', 'Property of a series whose mean, variance, and autocovariance remain constant over time.'),
    GlossaryTerm('ADF Test', 'Augmented Dickey-Fuller hypothesis test checking whether a unit root is present.'),
    GlossaryTerm('ACF / PACF', 'Autocorrelation and Partial Autocorrelation functions identifying MA(q) and AR(p) orders.'),
    GlossaryTerm('ARIMA(p,d,q)', 'Autoregressive Integrated Moving Average model combining d differences with p AR and q MA lags.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
