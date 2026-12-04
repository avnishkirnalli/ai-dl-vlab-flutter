import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ST-2 — Independent experiment unit.
/// Planned target: live. Implement simulation widget and pass `simulationBuilder: _buildSimulation`.
const Experiment st2Experiment = Experiment(

  id: 8,
  code: 'ST-2',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-2-sampling-distribution-and-central-limit-theorem',
  title: 'Sampling Distribution and Central Limit Theorem',
  tagline: 'Watch sample means converge to Normal',
  level: 'Beginner',
  topic: 'Statistics',
  minutes: 20,
  icon: Icons.stacked_bar_chart_rounded,
  gradient: [Color(0xFF0097A7), Color(0xFF006064)],
  aim: 'Draw samples from Skewed, Uniform, Bimodal, and Normal populations to observe the Central Limit Theorem and sigma / sqrt(n) standard error scaling.',
  outcomes: [
    'Distinguish a population distribution from the sampling distribution of its mean',
    'Verify that standard error shrinks proportionally to 1/sqrt(n)',
    'Explain why sample means approach Normal even for skewed or bimodal populations',
  ],
  prerequisites: ['ST-1'],
  unlocks: ['ST-3', 'ST-4', 'ST-6', 'ST-8', 'ML-1', 'ML-3', 'ML-7'],
  glossary: [
    GlossaryTerm('Sampling Distribution', 'Probability distribution of a statistic (such as sample mean) across repeated random samples.'),
    GlossaryTerm('Central Limit Theorem', 'Theorem stating sample means of size n converge toward N(mu, sigma/sqrt(n)) as n grows.'),
    GlossaryTerm('Standard Error', 'Standard deviation of the sampling distribution of the mean, equal to sigma / sqrt(n).'),
    GlossaryTerm('Skewness', 'Measure of distributional asymmetry around the mean.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
