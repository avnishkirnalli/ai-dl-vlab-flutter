import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-5 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st5Experiment = Experiment(

  id: 11,
  code: 'ST-5',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-5-bayesian-inference-simulator',
  title: 'Bayesian Inference Simulator',
  tagline: 'Update Beta priors with coin-flip likelihoods',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 20,
  icon: Icons.update_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Perform conjugate Beta-Binomial Bayesian updating from prior beliefs and observed coin-flip data to inspect posteriors and 95% credible intervals.',
  outcomes: [
    'Update Beta(alpha, beta) priors with Binomial counts to Beta(alpha+k, beta+n-k)',
    'Contrast how weak vs strong priors behave as sample size n grows',
    'Interpret a 95% Bayesian equal-tailed credible interval',
  ],
  prerequisites: ['ST-1'],
  unlocks: ['ST-9', 'ML-5', 'AI-5', 'AI-7'],
  glossary: [
    GlossaryTerm('Prior Distribution', 'Probability distribution expressing initial parameter beliefs before observing data.'),
    GlossaryTerm('Likelihood', 'P(data | theta): support the observed sample lends to each parameter value.'),
    GlossaryTerm('Posterior Distribution', 'Updated belief P(theta | data) proportional to prior times likelihood.'),
    GlossaryTerm('Credible Interval', 'Posterior interval containing 95% of parameter probability mass.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
