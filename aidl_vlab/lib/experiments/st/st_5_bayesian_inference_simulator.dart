import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_5_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St5Simulation();

/// ST-5 — Independent experiment unit.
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
  unlocks: ['AI-5'],
  glossary: [
    GlossaryTerm(
      'Prior Distribution',
      'Probability distribution expressing initial parameter beliefs before observing data.',
    ),
    GlossaryTerm(
      'Likelihood',
      'P(data | theta): support the observed sample lends to each parameter value.',
    ),
    GlossaryTerm(
      'Posterior Distribution',
      'Updated belief P(theta | data) proportional to prior times likelihood.',
    ),
    GlossaryTerm(
      'Credible Interval',
      'Posterior interval containing 95% of parameter probability mass.',
    ),
  ],
  theory: [
    TheorySection(
      'Bayes\' Theorem for Coin Bias',
      'We want to infer an unknown probability of heads theta in [0, 1] after observing k heads and t = n - k tails. Bayes\' theorem combines our prior density p(theta) with the Binomial likelihood P(data | theta) to yield the updated posterior density p(theta | data).',
      equation: 'p(theta | k, n) proportional to theta^k * (1 - theta)^(n - k) * p(theta)',
      equationCaption:
          'The posterior balances prior beliefs with the strength of observed evidence.',
      diagramId: 'st5-fig19',
    ),
    TheorySection(
      'Beta-Binomial Conjugacy',
      'A Beta(alpha, beta) prior is conjugate to the Binomial likelihood, meaning the posterior stays in the exact same Beta family with pseudo-counts simply added to observed counts. Total prior strength is alpha + beta, acting like imaginary previous flips.',
      equation: 'Beta(alpha, beta) + (k heads, t tails)  ->  Beta(alpha + k, beta + t)',
      equationCaption:
          'Conjugacy enables exact closed-form updating without numerical sampling.',
    ),
    TheorySection(
      'Posterior Mean and Prior Share',
      'The posterior mean is a weighted average of the prior mean alpha / (alpha + beta) and the observed sample proportion k / n. As n grows large, the prior share (alpha + beta) / (alpha + beta + n) shrinks toward 0 and the data dominate.',
      equation: 'E[theta | data] = (alpha + k) / (alpha + beta + n)',
      equationCaption:
          'Strong priors like Beta(20, 20) resist small samples but eventually yield to large n.',
    ),
    TheorySection(
      'Equal-Tailed 95% Credible Intervals',
      'Unlike a frequentist confidence interval, a Bayesian 95% credible interval [L, U] directly states that theta has 95% posterior probability of lying inside [L, U]. It is computed by inverting the regularized incomplete Beta CDF I_x(a, b) at 0.025 and 0.975.',
      equation: 'I_L(alpha\', beta\') = 0.025,   I_U(alpha\', beta\') = 0.975',
      equationCaption:
          'Evaluated numerically via Lanczos log-gamma, Lentz continued fractions, and 64-step bisection.',
    ),
  ],
  preTest: [
    Question(
      'If the prior is Beta(2, 2) and you observe 7 heads and 3 tails, what is the posterior distribution?',
      ['Beta(9, 5)', 'Beta(7, 3)', 'Beta(14, 6)', 'Beta(2, 2)'],
      0,
      'Add observed counts to prior pseudo-counts: alpha\' = 2 + 7 = 9, beta\' = 2 + 3 = 5.',
    ),
    Question(
      'What does the Flat prior Beta(1, 1) represent?',
      [
        'Every coin bias theta in [0, 1] is equally plausible before seeing data (Uniform(0, 1))',
        '100% certainty that theta = 0.5',
        'Zero probability for theta > 0.5',
        'A prior equivalent to 100 coin flips',
      ],
      0,
      'Beta(1, 1) has constant density 1.0 across [0, 1].',
    ),
    Question(
      'With prior Beta(1, 1) and data (7 heads, 3 tails), what is the posterior mean?',
      ['8 / 12 ≈ 0.667', '7 / 10 = 0.700', '1 / 2 = 0.500', '10 / 12 ≈ 0.833'],
      0,
      'E[theta | data] = (1 + 7) / (1 + 1 + 7 + 3) = 8 / 12 ≈ 0.667.',
    ),
    Question(
      'How does a Strong prior Beta(20, 20) compare to a Weak prior Beta(2, 2) after only 10 flips?',
      [
        'The strong prior keeps the posterior much closer to 0.5 because its prior share is 40/50 = 80%',
        'Both priors produce the exact same posterior',
        'The strong prior ignores its own beliefs',
        'The weak prior gives a narrower credible interval',
      ],
      0,
      'Prior strength alpha + beta = 40 outweighs n = 10 flips by 4 to 1.',
    ),
    Question(
      'What is the direct interpretation of a 95% Bayesian credible interval [L, U]?',
      [
        'Given the prior and data, there is 95% probability that theta lies between L and U',
        '95% of future coin flips will land between L and U',
        'The p-value equals 0.95',
        'Exactly 95% of prior beliefs were wrong',
      ],
      0,
      'Bayesian credible intervals make a direct probability statement about the parameter theta itself.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with the default Flat (1, 1) prior and 7 heads / 3 tails; inspect the Prior, Likelihood, and Posterior curves.',
      'The posterior is Beta(8, 4) with mean 0.667, pulled slightly from the sample proportion 0.700 toward 0.500.',
    ),
    ProcedureStep(
      'Switch between Flat (1, 1), Weak (2, 2), and Strong (20, 20) while keeping 7 heads and 3 tails.',
      'With Strong (20, 20), Prior share jumps to 80% and the posterior mean pulls tightly toward 0.540.',
    ),
    ProcedureStep(
      'Tap "+1 Head" and "+1 Tail" repeatedly (or slide Heads/Tails toward 80+) with Strong (20, 20) active.',
      'The Influence bar shifts from blue (Prior) to maroon (Data), showing the posterior converging toward the likelihood regardless of prior.',
    ),
    ProcedureStep(
      'Set both Heads and Tails to 0 and adjust Prior α and β to 0.5 each.',
      'Without data, the posterior equals the prior and exhibits a U-shaped density spiking near 0 and 1.',
    ),
    ProcedureStep(
      'Inspect the shaded 95% credible interval width at n = 10 vs n = 100.',
      'Larger sample size n concentrates posterior density sharply, shrinking the credible interval width.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For Strong prior Beta(20, 20) and observed 7 heads / 3 tails, what is the posterior mean?',
      ['27 / 50 = 0.540', '7 / 10 = 0.700', '20 / 40 = 0.500', '27 / 40 = 0.675'],
      0,
      '(20 + 7) / (20 + 20 + 7 + 3) = 27 / 50 = 0.540.',
    ),
    Question(
      'In the same case (Beta(20, 20) + 7H, 3T), what is the prior share percentage?',
      ['80%', '20%', '50%', '10%'],
      0,
      'Prior share = (alpha + beta) / (alpha + beta + n) = 40 / 50 = 80%.',
    ),
    Question(
      'As observed flips n -> infinity with fixed alpha and beta, what happens to the posterior mean?',
      [
        'It converges to the observed sample proportion k / n (the MLE)',
        'It stays fixed at the prior mean alpha / (alpha + beta)',
        'It diverges to infinity',
        'It always equals 0.5',
      ],
      0,
      'Prior share approaches 0 as n grows, so observed data overwhelm any finite prior.',
    ),
    Question(
      'Why is the Beta distribution said to be "conjugate" to the Binomial likelihood?',
      [
        'Multiplying a Beta prior by a Binomial likelihood yields a Beta posterior',
        'Beta and Binomial have the same variance',
        'Beta only takes integer inputs',
        'Conjugacy eliminates the need for data',
      ],
      0,
      'Closed-form membership in the same parametric family defines conjugacy.',
    ),
    Question(
      'When n = 0 (zero flips observed), what does the posterior equal?',
      [
        'The prior distribution Beta(alpha, beta)',
        'A spike at 0.5',
        'A Uniform(0, 1) distribution regardless of prior',
        'Undefined',
      ],
      0,
      'With no evidence to update beliefs, Beta(alpha + 0, beta + 0) = Beta(alpha, beta).',
    ),
    Question(
      'How is the equal-tailed 95% credible interval found mathematically?',
      [
        'By placing 2.5% probability mass in each tail: inverting the Beta CDF at 0.025 and 0.975',
        'Using mean ± 2.0 even for heavily skewed posteriors',
        'Taking the middle 50% of the prior',
        'Finding where the likelihood equals 0.95',
      ],
      0,
      'Inverting I_x(a, b) at 0.025 and 0.975 gives an exact equal-tailed 95% posterior interval.',
    ),
    Question(
      'What happens to the Beta(a, b) PDF at p = 0 when a < 1 (for example, Jeffreys prior Beta(0.5, 0.5))?',
      ['It diverges to +infinity', 'It equals 0', 'It equals 0.5', 'It becomes negative'],
      0,
      'The term p^(a - 1) blows up as p -> 0+ whenever a < 1.',
    ),
    Question(
      'Which numerical method evaluates I_x(a, b) in this simulator?',
      [
        'Lentz\'s continued fraction expansion with Lanczos log-gamma normalization',
        'Random coin flipping 100 times',
        'Linear interpolation between 0 and 1',
        'Simple Riemann sum with 4 boxes',
      ],
      0,
      'Lentz\'s method converges rapidly to ~3e-14 precision across the unit interval.',
    ),
    Question(
      'Which observation set makes the posterior Beta(1, 1) + data identical in shape to the scaled likelihood?',
      [
        'Any observation set under the flat prior Beta(1, 1)',
        'Only when heads == tails',
        'Only under Strong prior Beta(20, 20)',
        'Never',
      ],
      0,
      'Because Beta(1, 1) is constant 1, the posterior Beta(1 + k, 1 + t) is proportional to the likelihood alone.',
    ),
    Question(
      'If two analysts start with different priors (Flat vs Strong) and both collect 1,000 flips with 600 heads, what happens?',
      [
        'Both posteriors converge very closely around 0.60 with narrow credible intervals',
        'Their posteriors diverge further apart',
        'The Flat prior stays at 0.50',
        'The Strong prior stays at 0.50',
      ],
      0,
      'Large datasets dominate both priors so posterior beliefs agree closely.',
    ),
  ],
  references: [
    Reference(
      'Bayesian Data Analysis (3rd ed.)',
      'Andrew Gelman, John B. Carlin, Hal S. Stern et al. — CRC Press',
    ),
    Reference(
      'Numerical Recipes (Incomplete Beta Function & Lanczos Gamma)',
      'William H. Press, Saul A. Teukolsky, William T. Vetterling, Brian P. Flannery',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-5 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
