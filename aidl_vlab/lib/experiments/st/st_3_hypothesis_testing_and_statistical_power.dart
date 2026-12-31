import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_3_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St3Simulation();

/// ST-3 — Independent experiment unit.
const Experiment st3Experiment = Experiment(
  id: 9,
  code: 'ST-3',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-3-hypothesis-testing-and-statistical-power',
  title: 'Hypothesis Testing and Statistical Power',
  tagline: 'Test claims, p-values, alpha, and Type I/II errors',
  level: 'Intermediate',
  topic: 'Statistics',
  minutes: 25,
  icon: Icons.fact_check_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Run a guided hypothesis test and 100-study power simulation to connect p-values, significance level alpha, Type I/II errors, and sample size.',
  outcomes: [
    'Compute a two-sided one-proportion z-statistic and p-value',
    'Distinguish Type I false alarms (alpha) from Type II misses (beta)',
    'Measure how sample size n and alpha drive statistical power',
  ],
  prerequisites: ['ST-2'],
  unlocks: ['ST-4', 'ST-6', 'ST-7', 'ST-9', 'ML-2'],
  glossary: [
    GlossaryTerm(
      'Null Hypothesis (H0)',
      'Baseline claim tested against sample evidence until contradicted.',
    ),
    GlossaryTerm(
      'p-value',
      'Probability of observing data at least as extreme as the sample assuming H0 is true.',
    ),
    GlossaryTerm(
      'Type I Error (alpha)',
      'Incorrectly rejecting a true null hypothesis (false alarm).',
    ),
    GlossaryTerm(
      'Statistical Power',
      '1 - beta: probability of correctly rejecting a false null hypothesis.',
    ),
  ],
  theory: [
    TheorySection(
      'One-Proportion z-Test',
      'To test a café owner\'s null hypothesis H0: p = p0 = 0.50 against a two-sided alternative H1: p != 0.50, we draw a random sample of n residents without replacement, compute the sample share p_hat = tea / n, and standardize its distance from p0 using the null standard error.',
      equation: 'SE = sqrt(p0 * (1 - p0) / n),   z = (p_hat - p0) / SE',
      equationCaption:
          'Under H0, z follows approximately a standard Normal distribution N(0, 1).',
      diagramId: 'st3-fig11',
    ),
    TheorySection(
      'Two-Sided p-Value and Significance Level (alpha)',
      'The two-sided p-value measures how surprising a sample at least as extreme as |z| would be if H0 were actually true. We reject (doubt) the claim when p < alpha, where alpha is the chosen strictness threshold (0.10, 0.05, or 0.01). Failing to reject H0 does not prove it is true — only that the sample lacked strong enough evidence.',
      equation: 'p-value = 2 * (1 - Phi(|z|)),   reject H0 if p-value < alpha',
      equationCaption:
          'The surprise meter maps p-values on a log scale: fill = min(1, -log10(p) / 3).',
    ),
    TheorySection(
      'Type I Errors (False Alarms) vs Type II Errors (Missed Mistakes)',
      'Because samples vary randomly, any decision rule can err. A Type I error (false alarm) rejects H0 when H0 is actually true (rate controlled at alpha). A Type II error (beta) fails to reject H0 when H0 is actually false.',
      equation: 'alpha = P(Reject H0 | H0 true),   beta = P(Fail to reject | H0 false)',
      equationCaption:
          'Tightening alpha from 5% to 1% cuts false alarms but increases missed mistakes.',
    ),
    TheorySection(
      'Statistical Power and Sample Size',
      'Statistical power (1 - beta) is the long-run proportion of studies that correctly reject a false null hypothesis. Increasing sample size n shrinks the standard error SE = sqrt(p0(1-p0)/n), making a true shift (such as 65% vs 50%) stand out more reliably across repeated studies.',
      equation: 'Power = 1 - beta = P(Reject H0 | H0 false)',
      equationCaption:
          'Running 100 independent studies turns an abstract probability into an observable grid count.',
    ),
  ],
  preTest: [
    Question(
      'In the café claim experiment, what is the null hypothesis H0?',
      [
        'Half of the town prefers tea (p0 = 0.50)',
        'Everyone in town prefers coffee (p0 = 0.00)',
        '65% of the town prefers tea (p0 = 0.65)',
        'Sample size n equals 400',
      ],
      0,
      'The baseline claim being tested is p0 = 0.50 (half prefer tea).',
    ),
    Question(
      'What does a two-sided p-value measure?',
      [
        'The probability that H0 is true',
        'The probability of observing a sample at least as far from p0 as ours, assuming H0 is true',
        'The percentage of tea drinkers in the sample',
        'The size of the town population',
      ],
      1,
      'p-value evaluates surprise under the assumption that H0 holds.',
    ),
    Question(
      'What is a Type I error (false alarm)?',
      [
        'Rejecting a true null hypothesis H0',
        'Failing to reject a false null hypothesis H0',
        'Sampling too many people',
        'Using a two-sided test instead of one-sided',
      ],
      0,
      'A false alarm happens when random sampling makes us doubt a claim that is actually true.',
    ),
    Question(
      'If you make strictness alpha tighter (from 0.10 to 0.01), what happens to false alarms?',
      [
        'False alarms become rarer, while missed mistakes (Type II errors) become more likely',
        'Both false alarms and missed mistakes drop to zero',
        'False alarms increase to 10%',
        'The z-statistic changes automatically',
      ],
      0,
      'A stricter threshold requires stronger evidence to reject H0, trading fewer false alarms for lower power.',
    ),
    Question(
      'Why does increasing sample size n from 10 to 100 help detect a real difference?',
      [
        'It shrinks the standard error SE = sqrt(p0(1-p0)/n), making true shifts stand out more clearly',
        'It changes the true town proportion',
        'It removes alpha from the test',
        'It turns a two-sided test into a certainty',
      ],
      0,
      'Larger n narrows the sampling distribution around p0, boosting statistical power.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'In Step 1: The claim, keep "The café is wrong (65% prefer tea)", n = 50, α = Normal (5%), and tap "Let\'s test it".',
      'Advances to Step 2 with a shuffled 400-person town whose true preferences stay hidden until Step 4.',
    ),
    ProcedureStep(
      'In Step 2: Take a sample, tap "Ask them" and watch the ringed sample reveal tea vs coffee preferences, then tap "Next: make your call".',
      'The Sample card updates Asked, Expected tea, Got tea, and the expected vs got progress bars.',
    ),
    ProcedureStep(
      'In Step 3: Make your call, choose "I doubt the claim" or "I still believe it", tap "Check my call", toggle Strictness (α), and expand "Show the maths".',
      'The surprise meter compares p-value to the α strictness line, updates the verdict immediately, and shows p̂, SE, z, and p-value.',
    ),
    ProcedureStep(
      'Tap "Show the real town" to enter Step 4: Reveal the truth and inspect the stamped outcome card.',
      'All 400 town dots reveal their real preference and classify the decision as Correct catch, Missed mistake (Type II), Correct, or False alarm (Type I).',
    ),
    ProcedureStep(
      'Go to Step 5: Repeat it 100 times and tap "Run 100 studies" for n = 10 vs n = 100 (and try "The café is right (50%)" too).',
      'The 10x10 grid shows power rising sharply with larger n when the claim is wrong, and false alarms hovering near α × 100 when the claim is right.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For n = 100 and p0 = 0.50, what is the null standard error SE = sqrt(p0 * (1 - p0) / n)?',
      ['0.0500', '0.0250', '0.1000', '0.2500'],
      0,
      'sqrt(0.25 / 100) = sqrt(0.0025) = 0.0500.',
    ),
    Question(
      'In the same sample (n = 100, p0 = 0.50), if 60 people prefer tea (p̂ = 0.60), what is the z-statistic?',
      ['+2.000', '+1.000', '+0.500', '+4.000'],
      0,
      'z = (0.60 - 0.50) / 0.05 = +2.000.',
    ),
    Question(
      'Using z = 2.0, what is the approximate two-sided p-value?',
      ['0.0455', '0.0228', '0.5000', '0.9545'],
      0,
      '2 * (1 - Phi(2)) is about 0.0455, which is just below α = 0.05.',
    ),
    Question(
      'If p-value = 0.0455 and you switch Strictness from Normal (5%) to Strict (1%), how does the verdict change?',
      [
        'From rejecting H0 (doubt the claim) to failing to reject H0',
        'From failing to reject H0 to rejecting H0',
        'It stays identical',
        'The p-value drops to 0.01',
      ],
      0,
      '0.0455 < 0.05 (reject), but 0.0455 >= 0.01 (fail to reject).',
    ),
    Question(
      'When the town really has 50% tea drinkers and we run 100 studies at α = 5%, about how many studies should falsely doubt the claim?',
      ['About 5', 'About 50', 'About 95', 'Exactly 0'],
      0,
      'By design, α = 0.05 produces a ~5% Type I error rate under a true H0.',
    ),
    Question(
      'Why does "fail to reject H0" NOT mean "we proved the café is right"?',
      [
        'Because the sample may simply be too small or noisy to detect a genuine difference',
        'Because p-values are always zero when H0 is false',
        'Because z-tests only work when n = 400',
        'Because Type I error equals 100%',
      ],
      0,
      'Absence of strong evidence against H0 is not proof that H0 holds exactly.',
    ),
    Question(
      'In the Step 4 outcome matrix, when the claim is wrong (65%) and the test does NOT doubt it, what error occurred?',
      [
        'Type II error (missed mistake)',
        'Type I error (false alarm)',
        'Correct catch',
        'Correct keep',
      ],
      0,
      'Failing to reject a false null hypothesis is a Type II error (beta).',
    ),
    Question(
      'How does the Surprise Meter compute its fill height from a p-value p?',
      [
        'min(1, -log10(p) / 3)',
        '1 - p',
        'p * 100',
        'z / 10',
      ],
      0,
      'The log scale spreads small p-values visually: p = 0.10 fills 1/3, p = 0.01 fills 2/3, and p <= 0.001 fills 100%.',
    ),
    Question(
      'With n = 10 vs n = 100 in the 65% tea town at α = 5%, how does statistical power change?',
      [
        'Power increases sharply at n = 100 because SE shrinks by more than 3×',
        'Power decreases at n = 100',
        'Power stays at exactly 5%',
        'Power does not depend on sample size',
      ],
      0,
      'Larger n increases the signal-to-noise ratio |p_true - p0| / SE, catching false claims far more often.',
    ),
    Question(
      'What sampling method draws the resident indices in this simulation?',
      [
        'Partial Fisher-Yates random sampling without replacement',
        'Always picking the first n residents in row 1',
        'Sampling with replacement allowing duplicates',
        'Picking only tea drinkers',
      ],
      0,
      'Each study picks n distinct residents from the 400-person town without replacement.',
    ),
  ],
  references: [
    Reference(
      'Applied Statistics and Probability for Engineers',
      'Douglas C. Montgomery & George C. Runger — Wiley',
    ),
    Reference(
      'OpenIntro Statistics (Hypothesis Testing & Power)',
      'David Diez, Mine Çetinkaya-Rundel, Christopher D. Barr',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-3 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
