import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_7_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St7Simulation();

/// ST-7 — Independent experiment unit.
const Experiment st7Experiment = Experiment(
  id: 13,
  code: 'ST-7',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-7-design-of-experiments',
  title: 'Design of Experiments',
  tagline: 'Run replicated 2^k factorial designs and ANOVA',
  level: 'Advanced',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.grid_view_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Design replicated 2^k factorial experiments with randomized runs, main-effects/interaction plots, and 1-df ANOVA F-tests.',
  outcomes: [
    'Contrast full-factorial 2^k designs against one-factor-at-a-time testing',
    'Interpret non-parallel lines in an interaction plot',
    'Read SS, df, MS, F, and p-values in a replicated factorial ANOVA table',
  ],
  prerequisites: ['ST-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Factorial Design (2^k)', 'Experiment testing all combinations of k factors at Low (-1) and High (+1) levels.'),
    GlossaryTerm('Main Effect', 'Average response change when moving one factor from Low to High.'),
    GlossaryTerm('Interaction Effect', 'Case where one factor\'s effect depends on the level of another factor.'),
    GlossaryTerm('Pure Error', 'Within-cell variation across replicates used as the denominator MS_E in ANOVA F-tests.'),
  ],
  theory: [
    TheorySection(
      'Full Factorial 2^k Designs vs OFAT',
      'Testing one factor at a time (OFAT) holds all other factors constant and therefore cannot detect whether one factor\'s effect changes across levels of another factor. A 2^k full-factorial design tests all 2^k combinations of Low (-1) and High (+1) levels simultaneously, revealing both main effects and interactions.',
      diagramId: 'st7-fig24',
    ),
    TheorySection(
      'Coded Model & Conventional Effects',
      'In a balanced 2^k factorial model, each conventional main effect is the high-minus-low mean difference, and each interaction effect is half the difference between simple effects. Because coded variables x_i take values -1 and +1 (a span of 2 units), each regression coefficient equals effect / 2.',
      equation: 'y = beta0 + sum(effect_T / 2 * prod_{i in T} x_i) + epsilon\nEffect(T) = (2 / 2^k) * Contrast(T)',
      equationCaption: 'Dividing each conventional factorial effect by 2 maps it to the coded (-1, +1) model.',
    ),
    TheorySection(
      'ANOVA Decomposition & Pure Error',
      'With r replicates at every treatment combination, total variation (SS_Total) splits cleanly into orthogonal 1-df factorial effect sums of squares and within-cell pure error (SS_E). Pure error provides df_E = 2^k * (r - 1) degrees of freedom to form valid F-tests.',
      equation: 'SS(T) = r * Contrast(T)^2 / 2^k,   df(T) = 1\nMS_E = SS_E / (2^k * (r - 1)),   F(T) = MS(T) / MS_E',
      equationCaption: 'When r = 1, df_E = 0 so ANOVA F-tests and p-values cannot be computed.',
    ),
    TheorySection(
      'Reading Main-Effects & Interaction Plots',
      'Main-effects plots connect the average response at Low (-1) and High (+1) for each factor; steeper slopes mean larger main effects. Interaction plots draw one line per level of a second factor: parallel lines indicate little or no interaction, whereas diverging or crossing lines reveal a strong interaction.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with the default 2-factor design (A = 8, B = -4, AB = 6, 3 replicates, noise SD = 1.5).',
      'Verify there are 4 treatment combinations, 12 total observations, and 8 pure-error degrees of freedom.',
    ),
    ProcedureStep(
      'Inspect the Main-Effects plot and the A x B Interaction plot.',
      'Observe the non-parallel lines confirming the strong AB interaction (simple effect of A differs between B low and B high).',
    ),
    ProcedureStep(
      'Set Replicates per combination to 1.',
      'Check the ANOVA table banner: pure-error df drops to 0 and F-tests / p-values become unavailable.',
    ),
    ProcedureStep(
      'Set AB interaction to 0 and inspect the Interaction plot again.',
      'The two lines become nearly parallel (up to random noise), and the OFAT comparison shows similar simple effects.',
    ),
    ProcedureStep(
      'Switch to 3 factors (8 combinations) or 4 factors (16 combinations), toggle higher-order interactions, and tap New Seed.',
      'Observe how randomization changes run order while keeping the balanced factorial structure intact.',
    ),
  ],
  preTest: [
    Question(
      'How many unique treatment combinations exist in a 2^3 full-factorial design?',
      ['3', '6', '8', '9'],
      2,
      'With k = 3 factors at 2 levels each, there are 2^3 = 8 treatment combinations.',
    ),
    Question(
      'What is the main drawback of One-Factor-at-a-Time (OFAT) experimentation?',
      ['It cannot measure noise', 'It misses interactions between factors', 'It requires too many levels', 'It cannot randomize run order'],
      1,
      'Because OFAT varies only one factor at a time, it cannot detect whether one factor\'s effect depends on another factor.',
    ),
    Question(
      'What do parallel lines in an interaction plot indicate?',
      ['A very strong interaction', 'Little or no interaction between the two factors', 'Zero main effects', 'Missing replicates'],
      1,
      'Parallel lines mean the change from Low to High on the x-axis factor is the same at both levels of the other factor.',
    ),
    Question(
      'Why are runs randomized in a designed experiment?',
      ['To make the math harder', 'To reduce confounding from time-ordered drift or lurking nuisance variables', 'To eliminate all variance', 'To double the number of factors'],
      1,
      'Randomization distributes uncontrolled environmental or time-based effects evenly across treatments.',
    ),
    Question(
      'In a coded 2^k factorial design, what values represent the Low and High levels of a factor?',
      ['0 and 1', '-1 and +1', '1 and 2', '-2 and +2'],
      1,
      'Standard coded factorial levels are -1 (Low) and +1 (High).',
    ),
  ],
  postTest: [
    Question(
      'For a 2^2 design with r = 3 replicates per combination, how many pure-error degrees of freedom (df_E) are available?',
      ['3', '4', '8', '11'],
      2,
      'df_E = 2^k * (r - 1) = 4 * (3 - 1) = 8.',
    ),
    Question(
      'Why are ANOVA F-tests and p-values unavailable when r = 1 replicate per combination in a full model?',
      ['SS_Total is zero', 'Pure-error df is 0, leaving no within-cell error estimate MS_E', 'All effects cancel out', 'F is always negative'],
      1,
      'With only one observation per cell, all df are consumed by the factorial model terms and df_E = 0.',
    ),
    Question(
      'In a coded (-1, +1) model, if a conventional main effect A equals 8, what is the coded regression coefficient beta_A?',
      ['2', '4', '8', '16'],
      1,
      'Moving from -1 to +1 is a 2-unit span, so beta_A = effect / 2 = 8 / 2 = 4.',
    ),
    Question(
      'How many degrees of freedom does each factorial term (main effect or interaction) carry in a 2^k design?',
      ['1', '2', 'k', 'r - 1'],
      0,
      'Every contrast in a 2-level factorial design carries exactly 1 degree of freedom.',
    ),
    Question(
      'In a 2^4 design, how many total effect terms (main effects plus all interactions) exist?',
      ['4', '10', '15', '16'],
      2,
      'There are 2^4 - 1 = 15 orthogonal effect terms (4 main, 6 two-way, 4 three-way, 1 four-way).',
    ),
    Question(
      'What is the denominator of the ANOVA F-statistic for testing a factorial effect term?',
      ['SS_Total', 'MS_E (Mean Square Error from pure replicates)', 'Grand mean', 'Contrast sum'],
      1,
      'F(T) = MS(T) / MS_E compares the term\'s mean square against replicated pure error.',
    ),
    Question(
      'With A = 8 and AB = 6 (and other terms 0), what are the simple effects of A when B is Low (-1) vs High (+1)?',
      ['2 and 14', '8 and 8', '4 and 10', '-6 and +6'],
      0,
      'Simple effect of A is A - AB = 2 at B = -1, and A + AB = 14 at B = +1.',
    ),
    Question(
      'If noise standard deviation sigma = 0 while r >= 2, what happens to MS_E?',
      ['MS_E equals 0, so F = MS / 0 is undefined', 'MS_E equals 1', 'df_E becomes 0', 'All p-values equal 0.5'],
      0,
      'Without noise, all replicates in a cell are identical, giving SS_E = 0 and MS_E = 0.',
    ),
    Question(
      'Which probability distribution gives the upper-tail p-value for a 1-df factorial ANOVA test?',
      ['F(1, df_E) distribution', 'Uniform(0, 1)', 'Poisson(df_E)', 'Binomial(n, p)'],
      0,
      'Under the null hypothesis of zero effect, F = MS(T) / MS_E follows an F(1, df_E) distribution.',
    ),
    Question(
      'What is the relationship between SS_Total, SS_Model, and SS_Error in a balanced orthogonal 2^k factorial ANOVA?',
      ['SS_Total = SS_Model + SS_Error', 'SS_Total = SS_Model * SS_Error', 'SS_Total = SS_Model - SS_Error', 'They are unrelated'],
      0,
      'Orthogonal contrasts partition total sum of squares additively into model and pure-error components.',
    ),
  ],
  references: [
    Reference(
      'Design and Analysis of Experiments (10th ed.)',
      'Douglas C. Montgomery (2019) — Wiley',
    ),
    Reference(
      'Statistics for Experimenters (2nd ed.)',
      'George E. P. Box, J. Stuart Hunter, William G. Hunter (2005) — Wiley',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-7 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
