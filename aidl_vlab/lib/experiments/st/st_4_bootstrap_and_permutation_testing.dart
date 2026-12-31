import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_4_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St4Simulation();

/// ST-4 — Independent experiment unit.
const Experiment st4Experiment = Experiment(
  id: 10,
  code: 'ST-4',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-4-bootstrap-and-permutation-testing',
  title: 'Bootstrap and Permutation Testing',
  tagline: 'Resample data for CIs and exact p-values',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.shuffle_rounded,
  gradient: [Color(0xFF0097A7), Color(0xFF006064)],
  aim: 'Compare Bootstrap resampling (with replacement) for confidence intervals against exact and Monte Carlo Permutation tests (without replacement).',
  outcomes: [
    'Construct 95% percentile bootstrap confidence intervals for means, medians, or ratios',
    'Perform exact or Monte Carlo permutation tests under exchangeability',
    'Apply the Phipson-Smyth (b+1)/(m+1) p-value correction',
  ],
  prerequisites: ['ST-2', 'ST-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Bootstrap',
      'Resampling with replacement from observed data to estimate sampling variability and CIs.',
    ),
    GlossaryTerm(
      'Permutation Test',
      'Nonparametric test shuffling group labels without replacement to form a null distribution.',
    ),
    GlossaryTerm(
      'Percentile CI',
      'Confidence interval bounded by the 2.5th and 97.5th percentiles of bootstrap replicates.',
    ),
    GlossaryTerm(
      'Exchangeability',
      'Null assumption that group labels carry no information and can be permuted.',
    ),
  ],
  theory: [
    TheorySection(
      'Nonparametric Bootstrap (With Replacement)',
      'When parametric normality assumptions fail or the statistic has no simple closed-form standard error (such as medians, trimmed means, or ratios), the bootstrap treats each observed group as an empirical proxy for its population. We draw B independent resamples of size n_A from Group A and n_B from Group B with replacement and recompute the test statistic T* each time.',
      equation: 'SE_boot = sqrt((1 / (B - 1)) * sum_{b=1}^B (T*_b - T̄*)^2)',
      equationCaption:
          'Bootstrap approximates the sampling distribution of T around the observed estimate.',
      diagramId: 'st4-fig15',
    ),
    TheorySection(
      '95% Percentile Confidence Intervals',
      'Sorting the B bootstrap replicates T*_(1) <= ... <= T*_(B) directly gives a nonparametric 95% percentile confidence interval by taking the 2.5th and 97.5th percentiles. Unlike symmetric z-intervals, percentile CIs naturally reflect skewness in the sampling distribution.',
      equation: 'CI_95% = [ T*_(floor(0.025 * B)),  T*_(floor(0.975 * B)) ]',
      equationCaption:
          'If 0 (or 1 for a ratio) lies outside the CI, the data suggest a real group difference.',
    ),
    TheorySection(
      'Permutation Tests and Exchangeability (Without Replacement)',
      'Under the null hypothesis H0 of no group difference, observations are exchangeable: group labels carry no information. A permutation test pools all N = n_A + n_B observations and reassigns them into groups of size n_A and n_B without replacement. When C(N, n_A) <= 5000, the simulator enumerates every exact split.',
      equation: 'C(n_A + n_B, n_A) = (n_A + n_B)! / (n_A! * n_B!)',
      equationCaption:
          'For the worked example (5 vs 5), C(10, 5) = 252 splits yields an exact two-sided p = 4/252 ≈ 0.0159.',
    ),
    TheorySection(
      'Monte Carlo Permutations and Phipson-Smyth Correction',
      'For larger samples where exact enumeration is impractical (for example, C(16, 8) = 12,870), we draw M random permutations. Following Phipson and Smyth (2010), adding 1 to both numerator and denominator prevents impossible p = 0 results and guarantees valid Type I error control.',
      equation: 'p_exact = b / C(N, n_A),   p_MC = (b + 1) / (M + 1)',
      equationCaption:
          'Here b counts permutations with |T| >= |T_obs|.',
    ),
  ],
  preTest: [
    Question(
      'What is the key sampling difference between Bootstrap and Permutation testing?',
      [
        'Bootstrap resamples within each group WITH replacement; Permutation shuffles pooled labels WITHOUT replacement',
        'Bootstrap uses z-tables; Permutation uses chi-square tables',
        'Bootstrap always gives p = 0.05; Permutation always gives a CI',
        'Both shuffle pooled data without replacement',
      ],
      0,
      'Bootstrap estimates sampling variability for CIs by resampling with replacement; permutation simulates H0 exchangeability by shuffling labels without replacement.',
    ),
    Question(
      'For the worked example Group A = [12, 15, 14, 10, 13] and Group B = [16, 18, 15, 17, 19], how many exact splits exist?',
      ['C(10, 5) = 252', '10! = 3,628,800', '5 × 5 = 25', '10'],
      0,
      'Choosing 5 indices out of 10 pooled values gives C(10, 5) = 252 distinct group splits.',
    ),
    Question(
      'Which percentiles form the 95% percentile bootstrap confidence interval?',
      [
        '2.5th and 97.5th percentiles',
        '5th and 95th percentiles',
        '25th and 75th percentiles',
        '0th and 100th percentiles',
      ],
      0,
      'Leaving 2.5% in each tail captures the central 95% of bootstrap replicates.',
    ),
    Question(
      'Why is Δ Median or Trimmed Δ often preferred over Δ Mean on the Checkout Latency dataset?',
      [
        'Latency data has heavy right-tail outliers (8.5s, 6.2s) that skew the mean far more than the median or trimmed mean',
        'Means cannot be bootstrapped',
        'Medians always have zero variance',
        'Trimmed means ignore Group B completely',
      ],
      0,
      'Robust location statistics prevent a few extreme outliers from dominating the group comparison.',
    ),
    Question(
      'What assumption justifies shuffling group labels in a permutation test?',
      [
        'Exchangeability under H0 (group labels are arbitrary if there is no true difference)',
        'Perfect normality in both groups',
        'Equal sample sizes n_A = n_B = 30',
        'Zero variance inside Group A',
      ],
      0,
      'Under H0, all permutations of the group labels are equally likely.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start on Bootstrap (CIs) with the Worked (5 vs 5) preset and Δ Mean, then inspect Observed, Boot SE, and the 95% CI.',
      'Observed Δ = 4.200; the histogram highlights the central 95% percentile CI in green.',
    ),
    ProcedureStep(
      'Switch Method to Permutation Test on the same Worked (5 vs 5) preset.',
      'Because C(10, 5) = 252 ≤ 5000, the test runs an exact enumeration and reports p = 4/252 = 0.0159.',
    ),
    ProcedureStep(
      'Select Clinical (8 vs 8) under Permutation Test.',
      'Because C(16, 8) = 12,870 > 5000, the simulator switches automatically to Monte Carlo mode using Phipson-Smyth (b + 1) / (M + 1).',
    ),
    ProcedureStep(
      'Select Latency (10 vs 10) and compare Δ Mean vs Δ Median and Trimmed Δ in Bootstrap mode.',
      'Heavy outliers in Group A make Δ Mean much larger in magnitude and wider in CI than Δ Median or Trimmed Δ.',
    ),
    ProcedureStep(
      'Expand "Edit custom data", enter comma-separated numbers for Group A and Group B, and tap "Apply data".',
      'Both the strip plot and resampling distribution recompute immediately (invalid inputs display a validation message).',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'In the worked example (Group A mean 12.8, Group B mean 17.0), what is the exact two-sided permutation p-value for Δ Mean?',
      ['4 / 252 ≈ 0.0159', '1 / 252 ≈ 0.0040', '25 / 252 ≈ 0.0992', '0.5000'],
      0,
      'Exactly 4 of the 252 splits achieve |Δ| >= 4.2, giving p = 4 / 252 ≈ 0.0159.',
    ),
    Question(
      'Why does the Monte Carlo permutation test use p = (b + 1) / (M + 1) instead of b / M?',
      [
        'To include the observed sample itself as a valid permutation and prevent impossible p = 0 estimates',
        'To double the number of shuffles',
        'To convert a two-sided test into a one-sided test',
        'To shrink the CI width',
      ],
      0,
      'Phipson and Smyth (2010) showed (b+1)/(M+1) produces exact valid Type I error rates for Monte Carlo permutation tests.',
    ),
    Question(
      'Which null value would you check inside a 95% bootstrap CI for the Ratio of Means (mean B / mean A)?',
      ['1.0', '0.0', '0.5', '100.0'],
      0,
      'Two equal group means have a ratio of 1.0 (not 0.0).',
    ),
    Question(
      'When does this simulator switch from Exact permutation enumeration to Monte Carlo shuffling?',
      [
        'When C(n_A + n_B, n_A) > 5000',
        'When n_A != n_B',
        'Whenever Δ Median is selected',
        'Whenever B = 500',
      ],
      0,
      'Up to 5,000 splits can be enumerated instantaneously; larger totals use M random shuffles.',
    ),
    Question(
      'In the Bootstrap histogram, what do the green-shaded bars represent?',
      [
        'Bootstrap replicates falling inside the 95% percentile confidence interval [2.5%, 97.5%]',
        'Permutation splits rejecting H0',
        'Outliers removed by 20% trimming',
        'Group A data points',
      ],
      0,
      'Green highlights the central 95% region between the 2.5th and 97.5th percentile cutoffs.',
    ),
    Question(
      'In the Permutation histogram, what do the red-shaded bars represent?',
      [
        'Permuted test statistics at least as extreme as the observed statistic (|T| ≥ |T_obs|)',
        'Values inside the 95% CI',
        'Only positive differences',
        'Missing values',
      ],
      0,
      'The two-sided p-value is the fraction of null splits landing in these extreme red tails.',
    ),
    Question(
      'Increasing Bootstrap resamples B from 500 to 5,000 primarily reduces what?',
      [
        'Monte Carlo jitter in the estimated Boot SE and CI endpoints',
        'The true population standard deviation',
        'The observed statistic mean(B) − mean(A)',
        'The sample size n_A of the original dataset',
      ],
      0,
      'More resamples stabilize the empirical percentile estimates without changing the original data.',
    ),
    Question(
      'If Group A has mean 10 and Group B has mean 10 with identical variance, what happens in Bootstrap and Permutation?',
      [
        'Observed Δ ≈ 0, the 95% CI spans 0, and the permutation p-value is large',
        'The exact p-value is 0',
        'The ratio of means is 0',
        'Bootstrap SE is infinite',
      ],
      0,
      'No difference places the observed statistic right in the center of the null distribution.',
    ),
    Question(
      'What does a 20% trimmed mean remove before averaging a sorted array?',
      [
        'The lowest 20% and highest 20% of values (floor(0.2 * n) from each end)',
        'Only the single largest value',
        'All values less than 0',
        'Every second element',
      ],
      0,
      'Trimming floor(0.2 * n) points from each tail protects the mean against extreme outliers.',
    ),
    Question(
      'Why does the Bootstrap resample each group separately rather than pooling A and B together?',
      [
        'To preserve each group\'s empirical distribution when estimating the uncertainty of the observed difference',
        'Because pooling would reduce total sample size',
        'Because Group A and B cannot contain floats',
        'To enforce exact p = 4/252',
      ],
      0,
      'Bootstrap estimates sampling variance around the observed data, whereas pooling imposes the null hypothesis H0 for testing.',
    ),
  ],
  references: [
    Reference(
      'An Introduction to the Bootstrap',
      'Bradley Efron & Robert J. Tibshirani — Chapman & Hall/CRC',
    ),
    Reference(
      'Permutation P-values Should Never Be Zero (2010)',
      'Belinda Phipson & Gordon K. Smyth — Statistical Applications in Genetics and Molecular Biology',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-4 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
