import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_6_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St6Simulation();

/// ST-6 — Independent experiment unit.
const Experiment st6Experiment = Experiment(
  id: 12,
  code: 'ST-6',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-6-statistical-quality-control',
  title: 'Statistical Quality Control',
  tagline: 'Monitor process shifts with X-bar and R charts',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.query_stats_rounded,
  gradient: [Color(0xFF0097A7), Color(0xFF006064)],
  aim: 'Monitor process mean and variability with Shewhart X-bar and R control charts, 3-sigma limits, shift injection, and Average Run Length (ARL).',
  outcomes: [
    'Compute 3-sigma X-bar and R control limits using ASTM constants',
    'Detect out-of-control shifts and measure empirical detection delay',
    'Compare theoretical ARL_1 = 1/p against simulated run lengths',
  ],
  prerequisites: ['ST-2', 'ST-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Control Limits', 'LCL/UCL bounds set at +/-3 standard errors from the centerline to separate common vs special causes.'),
    GlossaryTerm('Subgroup Range (R)', 'Difference between maximum and minimum measurement within a rational subgroup.'),
    GlossaryTerm('Average Run Length (ARL)', 'Expected number of subgroups until a chart triggers an out-of-control signal.'),
    GlossaryTerm('Process Shift (delta)', 'Sustained mean displacement expressed in units of process standard deviation sigma_0.'),
  ],
  theory: [
    TheorySection(
      'Common vs Special Causes of Variation',
      'Every physical or algorithmic process exhibits natural variability. Walter A. Shewhart (1931) introduced control charts to separate predictable background noise (common causes inherent to the system) from assignable disruptions (special causes such as tool wear or calibration drift) that require investigation.',
      diagramId: 'st6-fig21',
    ),
    TheorySection(
      'Shewhart X-bar and R Control Limits',
      'Rational subgroups of size n are sampled regularly over time. The X-bar chart monitors process centering (means) while the R chart monitors within-subgroup dispersion (ranges). For n = 5, standard ASTM constants are d2 = 2.326, D3 = 0, and D4 = 2.114.',
      equation: 'X-bar:  CL = mu0,  UCL/LCL = mu0 +/- 3 * sigma0 / sqrt(n)\nR:  CL = R_bar,  UCL = D4 * R_bar,  LCL = D3 * R_bar,  sigma_hat = R_bar / d2',
      equationCaption: 'Under common-cause variation, 99.73% of subgroup means fall within +/-3 standard errors (alpha ≈ 0.0027).',
    ),
    TheorySection(
      'Average Run Length (ARL) Trade-Off',
      'ARL is the expected number of subgroups inspected before an out-of-control signal occurs. Wider limits cut false alarms but delay detection of real shifts; narrower limits catch shifts faster at the cost of frequent false alarms.',
      equation: 'ARL0 = 1 / alpha ≈ 370.4\np = P(Z > 3 - delta*sqrt(n)) + P(Z < -3 - delta*sqrt(n)),   ARL1 = 1 / p',
      equationCaption: 'Increasing subgroup size n shrinks the standard error and lowers ARL1 for a fixed shift delta.',
    ),
    TheorySection(
      'Worked Example (mu0 = 50, sigma0 = 2, n = 5, delta = 1.0)',
      'With standard error SE = 2 / sqrt(5) = 0.8944, the 3-sigma control limits are 50 +/- 3(0.8944) = [47.32, 52.68]. A sustained 1.0*sigma mean shift equals delta*sqrt(n) = 2.236 standard errors, giving single-sample detection probability p ≈ P(Z > 0.764) = 0.2224 and theoretical ARL1 = 1 / 0.2224 ≈ 4.5 subgroups.',
      equation: 'SE = 2 / sqrt(5) = 0.8944,   Limits = [47.32, 52.68],   ARL1 ≈ 4.5',
      equationCaption: 'In the simulation, a 1.0*sigma shift is typically flagged within 4 to 5 subgroups.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select the Worked Example preset (mu0 = 50, sigma0 = 2, n = 5, delta = +1.0 sigma).',
      'Inspect the 3-sigma X-bar limits [47.32, 52.68] and shift onset at subgroup #12.',
    ),
    ProcedureStep(
      'Switch to the In-Control preset (delta = 0) and tap Generate New Run several times.',
      'Verify how rare false alarms are when only common-cause variation acts (ARL0 ≈ 370.4).',
    ),
    ProcedureStep(
      'Compare Small Shift (+0.5 sigma) against Severe Shift (+2.0 sigma).',
      'Record how empirical detection delay tracks theoretical ARL1 (dropping from ~15.5 to ~1.2 subgroups).',
    ),
    ProcedureStep(
      'Increase subgroup size n from 5 to 9 under a moderate shift.',
      'Observe standard error shrinking from 0.8944 to 0.6667 and detection speeding up.',
    ),
    ProcedureStep(
      'Tap subgroups on the X-bar chart and scroll the Subgroup Inspection Table.',
      'Distinguish X-bar mean violations from R-chart dispersion violations.',
    ),
  ],
  preTest: [
    Question(
      'What does a Shewhart control chart primarily help distinguish?',
      ['Training vs test error', 'Common-cause vs special-cause variation', 'Linear vs nonlinear trends', 'Discrete vs continuous data'],
      1,
      'Control charts separate inherent common-cause noise from assignable special-cause disruptions.',
    ),
    Question(
      'Which chart monitors within-subgroup dispersion (spread)?',
      ['X-bar chart', 'R chart', 'Pareto chart', 'Histogram'],
      1,
      'The R (range) chart tracks spread within each rational subgroup.',
    ),
    Question(
      'For standard 3-sigma limits on an in-control Normal process, roughly what percent of subgroup means fall inside the limits?',
      ['68.3%', '95.0%', '99.73%', '100%'],
      2,
      'The area within +/-3 standard errors of a Normal mean is approximately 99.73%.',
    ),
    Question(
      'What is the approximate false-alarm probability alpha per subgroup for a 3-sigma X-bar chart?',
      ['0.05', '0.01', '0.0027', '0.37'],
      2,
      'Outside +/-3 sigma lies 1 - 0.9973 = 0.0027 probability in both tails combined.',
    ),
    Question(
      'What happens to the standard error sigma0 / sqrt(n) when subgroup size n is quadrupled?',
      ['It doubles', 'It stays constant', 'It is halved', 'It drops by a factor of 4'],
      2,
      'Because SE scales inversely with sqrt(n), multiplying n by 4 divides SE by sqrt(4) = 2.',
    ),
  ],
  postTest: [
    Question(
      'For mu0 = 50, sigma0 = 2, and n = 5, what is the standard error of the subgroup mean?',
      ['0.4000', '0.8944', '2.0000', '4.4721'],
      1,
      'SE = 2 / sqrt(5) ≈ 0.8944.',
    ),
    Question(
      'Using mu0 = 50, sigma0 = 2, and n = 5, what are the 3-sigma X-bar control limits?',
      ['[48.00, 52.00]', '[47.32, 52.68]', '[44.00, 56.00]', '[49.11, 50.89]'],
      1,
      '50 +/- 3 * 0.8944 = 50 +/- 2.683 = [47.32, 52.68].',
    ),
    Question(
      'What is the theoretical in-control Average Run Length (ARL0) for a 3-sigma Shewhart X-bar chart?',
      ['20.0', '100.0', '370.4', '1000.0'],
      2,
      'ARL0 = 1 / 0.0027 ≈ 370.4 subgroups.',
    ),
    Question(
      'For n = 5, what is the ASTM constant D4 used to compute the R chart UCL?',
      ['0.000', '0.577', '2.114', '2.326'],
      2,
      'For n = 5, D3 = 0, D4 = 2.114, d2 = 2.326, and A2 = 0.577.',
    ),
    Question(
      'For n <= 6, why is the lower control limit (LCL) of the R chart equal to 0?',
      ['Range is always 0', 'D3 = 0 because the lower 3-sigma bound would be negative', 'D4 = 0', 'Variance is ignored'],
      1,
      'Since range cannot be negative, D3 is clamped to 0 for n = 2 through n = 6.',
    ),
    Question(
      'When a process shifts by delta = 1.0*sigma with n = 5, what is the shift expressed in standard error units?',
      ['0.447', '1.000', '2.236', '5.000'],
      2,
      'Shift in SE = delta * sqrt(n) = 1.0 * sqrt(5) ≈ 2.236.',
    ),
    Question(
      'If single-sample detection probability is p = 0.2224, what is the theoretical ARL1?',
      ['0.22 subgroups', '2.2 subgroups', '4.5 subgroups', '22.2 subgroups'],
      2,
      'ARL1 = 1 / p = 1 / 0.2224 ≈ 4.5 subgroups.',
    ),
    Question(
      'Which action is considered a common mistake when reading a control chart?',
      ['Investigating points outside 3-sigma limits', 'Tweaking machine settings after every random in-control point', 'Monitoring both X-bar and R together', 'Using rational subgroups'],
      1,
      'Over-adjusting for common-cause variation (tampering) actually increases process variability.',
    ),
    Question(
      'If you increase subgroup size n from 5 to 9 while keeping delta = 0.8*sigma fixed, how does ARL1 change?',
      ['ARL1 increases', 'ARL1 decreases (faster detection)', 'ARL1 stays identical', 'ARL1 becomes infinite'],
      1,
      'Larger n increases delta * sqrt(n), raising detection probability p and lowering ARL1.',
    ),
    Question(
      'Which formula estimates the process standard deviation sigma_hat from the average subgroup range R_bar?',
      ['R_bar * D4', 'R_bar / d2', 'R_bar * A2', 'R_bar / sqrt(n)'],
      1,
      'The unbiased range-based estimator is sigma_hat = R_bar / d2.',
    ),
  ],
  references: [
    Reference(
      'Economic Control of Quality of Manufactured Product',
      'Walter A. Shewhart (1931) — Van Nostrand',
    ),
    Reference(
      'Controversies and Contradictions in Statistical Process Control',
      'William H. Woodall (2000) — Journal of Quality Technology, 32(4), 341-350',
    ),
    Reference(
      'Introduction to Statistical Quality Control (8th ed.)',
      'Douglas C. Montgomery (2019) — Wiley',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
