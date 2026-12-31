import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'st_1_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const St1Simulation();

/// ST-1 — Independent experiment unit.
const Experiment st1Experiment = Experiment(
  id: 7,
  code: 'ST-1',
  stage: StageId.st,
  simStatus: SimStatus.live,
  slug: 'st-1-probability-distributions-simulator',
  title: 'Probability Distributions Simulator',
  tagline: 'Explore Normal, Binomial, Poisson, and Exponential laws',
  level: 'Beginner',
  topic: 'Statistics',
  minutes: 20,
  icon: Icons.bar_chart_rounded,
  gradient: [Color(0xFF00897B), Color(0xFF004D40)],
  aim: 'Compute and visualize probability densities, mass functions, and interval probabilities for Normal, Binomial, Poisson, and Exponential distributions.',
  outcomes: [
    'Distinguish continuous PDFs from discrete PMFs',
    'Compute Normal tail/interval probabilities and Binomial/Poisson event probabilities',
    'Relate distribution parameters to mean and variance',
  ],
  prerequisites: ['MA-3'],
  unlocks: ['ST-2', 'ST-5', 'AI-3', 'AI-4'],
  glossary: [
    GlossaryTerm('PDF', 'Probability Density Function f(x) whose integral over an interval gives probability.'),
    GlossaryTerm('PMF', 'Probability Mass Function P(X = k) giving exact probabilities for discrete outcomes.'),
    GlossaryTerm('CDF', 'Cumulative Distribution Function F(x) = P(X <= x).'),
    GlossaryTerm('Expected Value', 'Probability-weighted long-run mean E[X] of a random variable.'),
  ],
  theory: [
    TheorySection(
      'PDFs, PMFs, and Cumulative Distribution Functions (CDF)',
      'For a discrete random variable, the Probability Mass Function (PMF) assigns an exact probability P(X = k) to each integer outcome, plotted as vertical bars that sum to 1. For a continuous random variable, the Probability Density Function (PDF) f(x) represents probability per unit length rather than probability itself—a common mistake is reading f(x) directly as a probability, even though f(x) can exceed 1 (for example, Exponential with rate λ > 1 near x = 0). Instead, probability equals the area under f(x), computed via the Cumulative Distribution Function F(x) = P(X <= x).',
      equation: 'F(x) = P(X <= x),   P(a < X <= b) = F(b) - F(a) = integral_a^b f(x) dx',
      equationCaption:
          'Continuous probabilities come from areas under f(x), while discrete probabilities come from bar heights P(X = k).',
      diagramId: 'st1-fig3',
    ),
    TheorySection(
      'Normal Distribution',
      'The Normal (Gaussian) distribution models symmetric bell-shaped continuous measurements clustered around a central mean μ, with spread controlled by standard deviation σ. Increasing μ shifts the entire curve without changing its shape; increasing σ widens and flattens the peak so total area remains 1. Interval probabilities P(a < X <= b) are evaluated by standardizing (x - μ)/σ and subtracting CDF values F(b) - F(a).',
      equation: 'f(x) = 1/(sigma * sqrt(2*pi)) * exp(-(x - mu)^2 / (2*sigma^2)),   E[X] = mu,   Var(X) = sigma^2',
      equationCaption:
          'About 68.27% of probability lies within μ ± σ and 95.45% within μ ± 2σ.',
    ),
    TheorySection(
      'Discrete Counting Laws: Binomial and Poisson',
      'The Binomial distribution counts successes k in n independent Bernoulli trials each with success probability p, weighting p^k (1 - p)^(n - k) by the combinatorial count C(n, k). The Poisson distribution counts random events occurring independently in a fixed interval at average rate λ, serving as the rare-event limit when n is large and p is small with np = λ.',
      equation: 'Binomial: P(X=k) = C(n,k) p^k (1-p)^(n-k)   |   Poisson: P(X=k) = e^(-lambda) * lambda^k / k!',
      equationCaption:
          'Binomial has E[X] = np, Var(X) = np(1 - p); Poisson has E[X] = Var(X) = λ.',
    ),
    TheorySection(
      'Exponential Waiting-Time Distribution',
      'The Exponential distribution models the continuous waiting time X until the next Poisson event when events occur at rate λ > 0 per unit time. Its density peaks at x = 0 with height λ and decays exponentially. A larger rate λ produces steeper decay and shorter average waits (1/λ), and the survival probability of waiting longer than x is given directly by 1 - F(x) = e^(-λx).',
      equation: 'f(x) = lambda * e^(-lambda*x) (x >= 0),   P(X > x) = e^(-lambda*x),   E[X] = 1/lambda,   Var(X) = 1/lambda^2',
      equationCaption:
          'Exponential waiting times are memoryless: P(X > s + t | X > s) = P(X > t).',
    ),
  ],
  preTest: [
    Question(
      'Why can a continuous Probability Density Function f(x) take values greater than 1 while still defining a valid distribution?',
      [
        'Because f(x) is density (probability per unit x), and only the integral/area over an interval must be <= 1',
        'Because continuous probabilities can exceed 100%',
        'Because the CDF F(x) is allowed to decrease',
        'Because f(x) is only defined on integers',
      ],
      0,
      'A PDF measures probability per unit length; for example, Exponential(λ = 2) has f(0) = 2 while the total area from 0 to infinity equals 1.',
    ),
    Question(
      'Given a continuous random variable with Cumulative Distribution Function F(x), how do you compute P(a < X <= b) for a <= b?',
      [
        'F(a) + F(b)',
        'F(b) - F(a)',
        'f(b) - f(a)',
        'F(a) / F(b)',
      ],
      1,
      'Since F(x) = P(X <= x) accumulates probability from -infinity to x, the probability in (a, b] is F(b) - F(a).',
    ),
    Question(
      'What happens to a Normal(μ, σ) bell curve when σ increases while μ stays fixed?',
      [
        'The curve shifts right without changing width',
        'The curve becomes wider and its peak becomes shorter',
        'The curve becomes narrower and taller',
        'The total area under the curve exceeds 1',
      ],
      1,
      'Larger σ spreads probability further from μ; because the total area must stay 1, the peak height 1/(σ√(2π)) decreases.',
    ),
    Question(
      'Which parameters define the mean and variance of a Binomial(n, p) distribution?',
      [
        'Mean = n/p, Variance = p(1 - p)',
        'Mean = np, Variance = np(1 - p)',
        'Mean = p, Variance = n^2 p',
        'Mean = n + p, Variance = np',
      ],
      1,
      'Summing n independent Bernoulli(p) trials gives E[X] = np and Var(X) = np(1 - p).',
    ),
    Question(
      'In an Exponential(λ) waiting-time model, what is the expected waiting time E[X]?',
      [
        'λ',
        'λ²',
        '1 / λ',
        'e^(-λ)',
      ],
      2,
      'Higher event rate λ means shorter waits between events: E[X] = 1/λ and Var(X) = 1/λ².',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Keep Normal selected in the Distribution picker with defaults μ = 0, σ = 1, a = −1, b = 1, and tap or drag across the curve.',
      'The shaded area shows P(−1 < X ≤ 1) = 0.6827 (68.27%), and dragging along the curve displays live x, f(x), and F(x) values.',
    ),
    ProcedureStep(
      'Drag Centre (μ) and Spread (σ), then push Interval start (a) past Interval end (b) (and vice versa).',
      'Normalization keeps a ≤ b automatically, shifts/rescales the bell curve, and updates F(b), F(a), Mean, and Variance in the Calculation card.',
    ),
    ProcedureStep(
      'Switch to Binomial in the Distribution picker, adjust n and p, and tap directly on bars in the PMF plot (or move slider k).',
      'Tapping any bar highlights k in maroon, moves the k slider, and displays C(n, k), P(X = k), np, and np(1 − p).',
    ),
    ProcedureStep(
      'Switch to Poisson, vary Average count (λ) from 0.5 to 15, and observe how the k range and bar heights adapt.',
      'As λ grows, the PMF shifts right, its dynamic range k_max expands, and Mean (λ) equals Variance (λ).',
    ),
    ProcedureStep(
      'Switch to Exponential, vary Rate (λ) and Waiting time (x), then tap Reset defaults.',
      'The right-tail area P(X > x) = e^(−λx) shrinks as x increases; Reset defaults restores λ = 0.5, x = 2 and clears any touch crosshair.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For the standard Normal distribution N(0, 1), what is P(−1 < X ≤ 1) rounded to four decimal places?',
      [
        '0.5000',
        '0.6827',
        '0.9545',
        '0.9973',
      ],
      1,
      'F(1) - F(-1) ≈ 0.8413 - 0.1587 = 0.6827 (68.27%), the classic one-standard-deviation rule.',
    ),
    Question(
      'In the Normal distribution panel, if a = 1.0 and b = 1.5 and you drag slider a to 2.5, how does normalize() keep the interval valid?',
      [
        'It clamps a to 1.5',
        'It advances b to 2.5 so a <= b remains satisfied',
        'It resets all sliders to defaults',
        'It returns a negative probability',
      ],
      1,
      'When slider a moves past b, b is pulled forward to match a; when slider b moves below a, a is pulled back to match b.',
    ),
    Question(
      'For Binomial(n = 10, p = 0.5, k = 5), which calculation gives P(X = 5)?',
      [
        'C(10, 5) * 0.5^5 * 0.5^5 = 252 / 1024 ≈ 0.2461',
        '10 * 0.5 = 5.0',
        'e^(-5) * 5^5 / 5!',
        '0.5^10 ≈ 0.0010',
      ],
      0,
      'C(10, 5) = 252 and (0.5)^10 = 1/1024, giving 252/1024 = 0.24609375 (24.61%).',
    ),
    Question(
      'In Binomial(n, p), for what value of p is the variance np(1 - p) maximized for a fixed n?',
      [
        'p = 0',
        'p = 0.25',
        'p = 0.5',
        'p = 1',
      ],
      2,
      'p(1 - p) is a concave parabola peaking at p = 0.5, where outcome uncertainty is greatest; at p = 0 or 1, variance is 0.',
    ),
    Question(
      'For Poisson(λ = 3, k = 2), what are Mean and Variance?',
      [
        'Mean = 2, Variance = 3',
        'Mean = 3, Variance = 3',
        'Mean = 3, Variance = 9',
        'Mean = 1/3, Variance = 1/9',
      ],
      1,
      'A defining property of the Poisson(λ) distribution is that both its mean and variance equal λ.',
    ),
    Question(
      'Why does Poisson(λ) with small λ look right-skewed, while Poisson(λ = 15) looks nearly symmetric around 15?',
      [
        'Because Poisson is bounded at k >= 0; when λ is small the zero boundary clips the left tail, whereas for larger λ the distribution spreads symmetrically around λ',
        'Because Poisson switches into an Exponential curve above λ = 10',
        'Because k! becomes negative for large λ',
        'Because variance drops to zero as λ grows',
      ],
      0,
      'When λ is far from 0, Poisson(λ) concentrates near λ and approximates a symmetric bell shape (Normal(λ, λ)).',
    ),
    Question(
      'In the Exponential distribution with rate λ = 0.5 and waiting time x = 2, what is the shaded survival probability P(X > 2)?',
      [
        '1 - e^(-1) ≈ 0.6321',
        'e^(-1) ≈ 0.3679',
        '0.5 * e^(-1) ≈ 0.1839',
        'e^(-2) ≈ 0.1353',
      ],
      1,
      'P(X > x) = e^(-λx) = e^(-0.5 * 2) = e^(-1) ≈ 0.3679 (36.79%).',
    ),
    Question(
      'If Exponential rate λ increases from 0.5 to 2.0, how does the PDF at x = 0 and the mean waiting time change?',
      [
        'f(0) increases from 0.5 to 2.0, and mean decreases from 2.0 to 0.5',
        'f(0) decreases from 0.5 to 0.25, and mean increases to 4.0',
        'Both f(0) and mean stay equal to 1.0',
        'f(0) becomes 0 and mean becomes 2.0',
      ],
      0,
      'At x = 0, f(0) = λ = 2.0 (exceeding 1!), while mean waiting time E[X] = 1/λ drops to 0.5.',
    ),
    Question(
      'On the Binomial(n = 20, p = 0.5) PMF plot, why does the dashed vertical "mean" line pass directly through the center of bar k = 10?',
      [
        'Because mean = np = 20 * 0.5 = 10, and the PMF aligns each integer bar center at x = k',
        'Because the median is always 0',
        'Because Binomial bars are drawn only up to k = n/2',
        'Because the mean is hardcoded to the middle of the canvas',
      ],
      0,
      'When p = 0.5, the Binomial distribution is symmetric around np = 10, which aligns with the center of bar 10.',
    ),
    Question(
      'When you tap bar k = 4 on the Poisson PMF chart with λ = 3, what updates in the simulator?',
      [
        'Only the legend color changes',
        'Slider k moves to 4, bar 4 highlights in maroon, and the Calculation card updates P(X = 4)',
        'The distribution switches back to Normal',
        'λ is automatically set to 4',
      ],
      1,
      'Tapping a discrete PMF bar directly selects k, keeping the plot, readout, slider, and Calculation table synchronized.',
    ),
  ],
  references: [
    Reference(
      'Univariate Distribution Relationships',
      'Lawrence M. Leemis & Jacquelyn T. McQueston (2008) — The American Statistician, 62(1), 45–53',
    ),
    Reference(
      'Continuous Univariate Distributions / Univariate Discrete Distributions',
      'Norman L. Johnson, Samuel Kotz & N. Balakrishnan — Wiley',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: ST-1 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
