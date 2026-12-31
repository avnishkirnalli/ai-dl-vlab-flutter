import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_2_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St2Simulation();

/// ST-2 — Independent experiment unit.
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
  aim:
      'Draw samples from Skewed, Uniform, Bimodal, and Normal populations to observe the Central Limit Theorem and sigma / sqrt(n) standard error scaling.',
  outcomes: [
    'Distinguish a population distribution from the sampling distribution of its mean',
    'Verify that standard error shrinks proportionally to 1/sqrt(n)',
    'Explain why sample means approach Normal even for skewed or bimodal populations',
  ],
  prerequisites: ['ST-1'],
  unlocks: ['ST-3', 'ST-4', 'ST-6', 'ST-8', 'ML-1'],
  glossary: [
    GlossaryTerm(
      'Sampling Distribution',
      'Probability distribution of a statistic (such as sample mean) across repeated random samples.',
    ),
    GlossaryTerm(
      'Central Limit Theorem',
      'Theorem stating sample means of size n converge toward N(mu, sigma/sqrt(n)) as n grows.',
    ),
    GlossaryTerm(
      'Standard Error',
      'Standard deviation of the sampling distribution of the mean, equal to sigma / sqrt(n).',
    ),
    GlossaryTerm(
      'Skewness',
      'Measure of distributional asymmetry around the mean.',
    ),
  ],
  theory: [
    TheorySection(
      'Population, Sample, and Sampling Distribution',
      'A population has mean mu and standard deviation sigma. Drawing a random sample of size n produces a sample mean X_bar. Repeating this sampling process many times yields the sampling distribution of X_bar, which describes how sample averages fluctuate around mu. Its center equals the population mean, while its spread—the Standard Error (SE)—shrinks inversely with sqrt(n). Consequently, halving the standard error requires quadrupling the sample size (4x).',
      equation: 'E[X_bar] = mu,   SE = SD(X_bar) = sigma / sqrt(n)',
      equationCaption:
          'Sample averages stay unbiased at mu while their spread narrows by 1 / sqrt(n).',
      diagramId: 'st2-fig8',
    ),
    TheorySection(
      'The Central Limit Theorem (CLT)',
      'For independent, identically distributed observations from any population with finite variance sigma^2, the standardized sample mean converges in distribution to a standard normal N(0, 1) as n grows—regardless of whether the underlying population is skewed, uniform, or bimodal. Furthermore, the skewness of X_bar decreases as population_skewness / sqrt(n), explaining why heavily skewed populations need larger n (such as n >= 30) to appear symmetric.',
      equation:
          'Z = (X_bar - mu) / (sigma / sqrt(n)) -> Normal(0, 1),   Skew(X_bar) = Skew(X) / sqrt(n)',
      equationCaption:
          'Averages become approximately Gaussian even when individual values are non-normal.',
    ),
    TheorySection(
      'Law of Large Numbers vs Central Limit Theorem',
      'The Law of Large Numbers (LLN) guarantees that a single sample mean X_bar converges in probability toward the true population mean mu as n -> infinity. The Central Limit Theorem (CLT) goes further by characterizing the bell-shaped geometry and sigma / sqrt(n) scale of the remaining random fluctuations around mu. A larger n does not reshape the underlying population; it only narrows the sampling distribution of the mean.',
      equation: 'LLN: X_bar -> mu   |   CLT: X_bar ~approx N(mu, sigma / sqrt(n))',
      equationCaption:
          'LLN tells us where X_bar converges; CLT tells us the shape and spread of its error.',
    ),
    TheorySection(
      'Worked Example: Exponential Population (n = 30 vs n = 120)',
      'Consider a strongly right-skewed exponential population with mu = 1, sigma = 1, and skewness = 2.0. At sample size n = 30, the theoretical standard error drops to 1 / sqrt(30) = 0.1826 and skewness falls to 2.0 / sqrt(30) = 0.365. Quadrupling the sample size to n = 120 cuts the theoretical standard error in half to 1 / sqrt(120) = 0.0913, concentrating sample averages tightly around mu = 1.',
      equation:
          'n = 30: SE = 0.1826, Skew = 0.365   |   n = 120: SE = 0.0913, Skew = 0.183',
      equationCaption:
          'Quadrupling sample size from 30 to 120 halves the standard error.',
    ),
  ],
  preTest: [
    Question(
      'What is the expected value (mean) of the sampling distribution of the sample mean X_bar?',
      [
        'The population mean mu',
        'mu / sqrt(n)',
        'sigma / sqrt(n)',
        'Always 0 regardless of the population',
      ],
      0,
      'The sample mean is an unbiased estimator of the population mean, so E[X_bar] = mu.',
    ),
    Question(
      'If a population has standard deviation sigma and you take samples of size n, what is the Standard Error (SE) of X_bar?',
      [
        'sigma * sqrt(n)',
        'sigma / n',
        'sigma / sqrt(n)',
        'sigma^2 / n',
      ],
      2,
      'The variance of X_bar is sigma^2 / n, so its standard deviation (standard error) is sigma / sqrt(n).',
    ),
    Question(
      'To cut the Standard Error of the sample mean in half, how must the sample size n change?',
      [
        'Double n (2x)',
        'Quadruple n (4x)',
        'Halve n (0.5x)',
        'Multiply n by 10 (10x)',
      ],
      1,
      'Since SE is proportional to 1 / sqrt(n), multiplying n by 4 divides SE by sqrt(4) = 2.',
    ),
    Question(
      'According to the Central Limit Theorem, what happens to the distribution of X_bar as sample size n increases?',
      [
        'It stays identical to the underlying population shape',
        'It approaches a Normal distribution centered at mu with standard deviation sigma / sqrt(n)',
        'It always becomes a uniform flat distribution',
        'Its spread grows wider proportionally to sqrt(n)',
      ],
      1,
      'CLT states that sample means of independent draws with finite variance converge toward N(mu, sigma / sqrt(n)).',
    ),
    Question(
      'Which statement best distinguishes the underlying population from the sampling distribution?',
      [
        'Both distributions shrink as n increases',
        'Larger n narrows the sampling distribution of X_bar, while the population distribution itself stays unchanged',
        'The population distribution only exists for Normal data',
        'The sampling distribution describes individual raw observations',
      ],
      1,
      'Collecting larger samples does not alter how individuals vary in the population; it only reduces the variability of sample averages.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Open Guided Scenarios & Setup and test the Worked Example: Skewed (n = 30) and Quadruple Sample Size (n = 120) scenario chips.',
      'Theoretical SE halves from 0.1826 to 0.0913 and the histogram narrows visibly around mu = 1.00.',
    ),
    ProcedureStep(
      'Use the Population picker to switch between Skewed, Uniform, Bimodal, and Normal.',
      'Plot 1 updates the underlying population density curve, mu line, and latest sample strip, while Plot 2 resets to 500 fresh sample means for that shape.',
    ),
    ProcedureStep(
      'Select different Sample Size chips (n = 2, 5, 10, 25, 30, 50, 100, 120) on the Skewed population.',
      'Small n = 2 shows lingering positive skewness, whereas n >= 30 shifts Sample Skewness closer to 0 and aligns the histogram with the blue Normal curve.',
    ),
    ProcedureStep(
      'Tap Draw 1 Sample, +100 Samples, +1,000 Samples, Stream Samples / Pause Stream, and Reset Data in Sampling Actions.',
      'Draw 1 Sample plots individual points and the red diamond x_bar in Plot 1; batch and stream controls populate Plot 2 toward 2,500 samples, and Reset Data clears collected means.',
    ),
    ProcedureStep(
      'Toggle Show Theoretical N(mu, sigma/sqrt(n)) Curve and tap any histogram bar on Plot 2.',
      'Toggling hides or reveals the blue Gaussian overlay and +/-1 SE band; tapping a bar highlights it and prints its exact interval, count, and density.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For the exponential population (mu = 1, sigma = 1, skewness = 2.0) at n = 30, what are the theoretical SE and skewness of X_bar?',
      [
        'SE = 0.1826, skewness = 0.365',
        'SE = 0.0333, skewness = 0.067',
        'SE = 1.0000, skewness = 2.000',
        'SE = 0.5000, skewness = 1.000',
      ],
      0,
      'SE = 1 / sqrt(30) = 0.1826 and Skew(X_bar) = 2 / sqrt(30) = 0.365.',
    ),
    Question(
      'Why does the Bimodal Paradox (peaks at 2 and 8, almost empty at 5) produce a single peak at x = 5 in the sampling distribution?',
      [
        'Because samples of size n = 25 mix draws from both peaks, so their averages cluster around the overall mean mu = 5',
        'Because the simulation deletes values near 2 and 8',
        'Because bimodal populations have zero standard deviation',
        'Because X_bar always equals the mode of the population',
      ],
      0,
      'Roughly half of each sample comes from near 2 and half from near 8, pulling the sample mean close to (2 + 8)/2 = 5.',
    ),
    Question(
      'On the Skewed population, what happens when you compare n = 2 (Small Sample Trap) with n = 30?',
      [
        'n = 2 has smaller SE than n = 30',
        'n = 2 remains noticeably right-skewed (predicted skewness 2/sqrt(2) = 1.41), whereas n = 30 is much closer to Normal',
        'n = 2 changes the population into a Normal bell curve',
        'Both have identical histogram widths',
      ],
      1,
      'Skewness decays as 1 / sqrt(n), so very small samples from asymmetric populations retain substantial skewness.',
    ),
    Question(
      'What does the red diamond marker in Plot 1 (Underlying Population Distribution) represent?',
      [
        'The population median',
        'The mean x_bar of the single most recently drawn sample',
        'The theoretical standard error',
        'The maximum value ever sampled',
      ],
      1,
      'Plot 1 shows the individual raw points of the latest sample as dots and marks their sample mean x_bar with a red diamond.',
    ),
    Question(
      'In Plot 2, why is the histogram scaled as density = count / (N * binWidth) rather than raw counts?',
      [
        'So the total bar area integrates to 1 and can be compared directly against the theoretical Normal PDF N(mu, sigma / sqrt(n))',
        'To make all bars have equal height',
        'Because raw counts cannot be drawn on a chart',
        'So the empirical mean equals the variance',
      ],
      0,
      'Probability density scaling ensures the histogram area sums to 1.0, matching the unit area under the Normal PDF curve.',
    ),
    Question(
      'For the Uniform [0, 10] population (mu = 5, sigma = 10 / sqrt(12) approx 2.887), approximately what is the theoretical SE when n = 100?',
      [
        '0.2887',
        '2.8867',
        '0.0289',
        '0.5000',
      ],
      0,
      'SE = (10 / sqrt(12)) / sqrt(100) = 2.88675 / 10 = 0.2887.',
    ),
    Question(
      'What does the shaded vertical band around mu when Show Theoretical Curve is enabled represent?',
      [
        'The range [0, 10]',
        'One theoretical standard error around the mean: [mu - SE, mu + SE]',
        'The 99.9% tail region',
        'The interquartile range of the raw population',
      ],
      1,
      'The light band highlights mu +/- sigma / sqrt(n), within which roughly 68% of sample means fall once CLT applies.',
    ),
    Question(
      'Which theorem explains why a single sample mean gets arbitrarily close to mu as n grows, while another explains its bell-shaped error distribution?',
      [
        'Law of Large Numbers explains convergence to mu; Central Limit Theorem explains the Normal shape and sigma / sqrt(n) spread',
        'Central Limit Theorem forbids convergence to mu',
        'Law of Large Numbers requires the population to be Normal first',
        'Both theorems state that population skewness increases with n',
      ],
      0,
      'LLN governs convergence of X_bar -> mu; CLT describes the Gaussian distribution of scaled deviations around mu.',
    ),
    Question(
      'When you switch from Skewed (n = 30) to Quadruple Sample Size (n = 120), what happens to the blue Normal curve peak in Plot 2?',
      [
        'It becomes half as tall and twice as wide',
        'It becomes twice as tall and half as wide because SE halves',
        'It disappears completely',
        'It shifts from mu = 1 to mu = 4',
      ],
      1,
      'Since Normal PDF area remains 1 and peak height is 1 / (SE * sqrt(2*pi)), halving SE doubles the peak height.',
    ),
    Question(
      'Why does the Bimodal population (two peaks at 2 and 8, each with sd = 0.7) have a total population standard deviation greater than 3.0?',
      [
        'Because observations are split 3 units away from the mean mu = 5 on each side, giving variance 0.7^2 + 3^2 = 9.49 and sigma approx 3.081',
        'Because the mean is 8 instead of 5',
        'Because skewness equals 3.0',
        'Because Box-Muller multiplies sd by 10',
      ],
      0,
      'By total variance, Var(X) = within-mode variance (0.7^2) + between-mode variance (3^2) = 9.49, so sigma = sqrt(9.49) approx 3.081.',
    ),
  ],
  references: [
    Reference(
      'Univariate Distribution Relationships',
      'Lawrence M. Leemis & Jacquelyn T. McQueston (2008) — The American Statistician, 62(1), 45–53',
    ),
    Reference(
      'A History of the Central Limit Theorem: From Classical to Modern Probability Theory',
      'Hans Fischer (2011) — Springer',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-2 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
