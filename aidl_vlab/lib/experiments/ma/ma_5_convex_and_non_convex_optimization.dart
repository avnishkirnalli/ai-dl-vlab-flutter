import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ma_5_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ma5Simulation();

/// MA-5 — Independent experiment unit.
const Experiment ma5Experiment = Experiment(

  id: 5,
  code: 'MA-5',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-5-convex-and-non-convex-optimization',
  title: 'Convex and Non-Convex Optimization',
  tagline: 'Race GD, Momentum, and Adam on 2D surfaces',
  level: 'Advanced',
  topic: 'Mathematics',
  minutes: 25,
  icon: Icons.terrain_rounded,
  gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  aim: 'Compare Gradient Descent, Momentum, and Adam trajectories across convex bowls, saddles, Rosenbrock valleys, and multimodal Rastrigin surfaces.',
  outcomes: [
    'Contrast optimization behavior on convex vs non-convex 2D landscapes',
    'Explain how Adam combines first and second gradient moments',
    'Diagnose saddle-point stalls and multi-start sensitivity',
  ],
  prerequisites: ['MA-3'],
  unlocks: ['SC-6', 'DL-1', 'AI-4'],
  glossary: [
    GlossaryTerm('Convex Function', 'Bowl-shaped function where every local minimum is guaranteed to be a global minimum.'),
    GlossaryTerm('Saddle Point', 'Stationary point with zero gradient that curves upward in some directions and downward in others.'),
    GlossaryTerm('Rosenbrock Valley', 'Classic non-convex curved canyon test surface with slow gradient-descent progress.'),
    GlossaryTerm('Adam Optimizer', 'Adaptive Moment Estimation combining bias-corrected gradient mean and squared-gradient scaling.'),
  ],
  theory: [
    TheorySection(
      '1. Convex functions',
      'A function is convex if the straight line between any two points on its graph stays on or above the graph. Equivalently, its Hessian H is positive semidefinite everywhere. Every local minimum of a convex function is a global minimum.',
      equation: 'f(θx + (1−θ)y) ≤ θf(x) + (1−θ)f(y),   0 ≤ θ ≤ 1',
      diagramId: 'ma5-fig1',
    ),
    TheorySection(
      '2. Classifying critical points with the Hessian',
      'At a critical point (∇f = 0), inspect the eigenvalues of the Hessian H:\n• All positive → Local minimum (e.g. x² + y²)\n• All negative → Local maximum (e.g. −x² − y²)\n• Mixed signs → Saddle point (e.g. x² − y²)',
    ),
    TheorySection(
      '3. Conditioning and narrow valleys',
      'The condition number κ = λ_max / λ_min measures how elongated contours are. Large κ causes zig-zag crawling across steep canyon walls. On Rosenbrock f(x, y) = (1−x)² + 100(y−x²)², at (1, 1) the Hessian has eigenvalues ≈ 1001.6 and 0.40 → κ ≈ 2500.',
      equation: 'Error shrinkage per GD step ≈ (κ − 1) / (κ + 1)',
      diagramId: 'ma5-fig5',
    ),
    TheorySection(
      '4. Non-convex landscapes and saddle points',
      'Surfaces like Rastrigin have many local traps so results depend on initialization. In high-dimensional deep learning, saddle points surrounded by flat plateaus are a major obstacle because gradients vanish even away from minima.',
    ),
    TheorySection(
      '5. Optimizers compared',
      '• Gradient descent: steps directly opposite the gradient.\n• Momentum: accumulates velocity to glide along valley floors and cross shallow plateaus.\n• Adam: maintains bias-corrected running averages of gradients (m) and squared gradients (s) to adapt step size per coordinate (defaults α=0.001, β₁=0.9, β₂=0.999, ε=10⁻⁸).',
      equation: 'θ ← θ − α · m̂ / (√ŝ + ε)',
    ),
    TheorySection(
      'Assumptions and limitations',
      '• Uses 2D test surfaces for contour visualization; neural loss landscapes have millions of dimensions.\n• Multi-start runs map basins of attraction but cannot prove global optimality.\n• None of these optimizers guarantees the global minimum on non-convex surfaces.',
    ),
    TheorySection(
      'Applications',
      '• Training deep neural networks and choosing optimizers/schedules (DL-1, DL-2).\n• Contrasting gradient-based solvers with gradient-free global search such as Genetic Algorithms (AI-4).',
    ),
    TheorySection(
      'Worked example',
      'For f(x, y) = x² − y², ∇f = (2x, −2y) so the only critical point is (0, 0). The Hessian is diag(2, −2) with mixed-sign eigenvalues, confirming a saddle. Starting on the x-axis slides into (0, 0) and stalls; any y ≠ 0 escapes downhill along y.',
    ),
  ],
  preTest: [
    Question(
      'What guarantee holds for any differentiable convex function?',
      [
        'Every local minimum is also a global minimum',
        'It has infinitely many saddle points',
        'Gradient descent always diverges',
        'The gradient is constant everywhere',
      ],
      0,
      'Convexity prevents isolated suboptimal local minima.',
    ),
    Question(
      'What is a saddle point on a 2D surface?',
      [
        'A point where the gradient is infinite',
        'A stationary point (grad = 0) that curves upward in one direction and downward in another',
        'Always the global minimum',
        'A point outside the domain',
      ],
      1,
      'For f(x, y) = x^2 - y^2, (0, 0) has grad = (0, 0) but f increases along x and decreases along y.',
    ),
    Question(
      'Why does plain Gradient Descent zig-zag on the Rosenbrock valley?',
      [
        'The surface is undefined at (1, 1)',
        'Steep canyon walls create large gradients across the valley while the floor slopes gently',
        'The learning rate is always zero',
        'Rosenbrock has no gradient',
      ],
      1,
      'Ill-conditioned curvature causes steps to bounce across the steep walls rather than along the valley.',
    ),
    Question(
      'What two running averages does the Adam optimizer maintain?',
      [
        'Position and step count',
        'First moment (mean of gradients) and second moment (mean of squared gradients)',
        'Hessian eigenvalues and determinant',
        'Minimum and maximum loss only',
      ],
      1,
      'Adam combines momentum-like m_t with RMSProp-like v_t and bias-corrects both.',
    ),
    Question(
      'Why is multi-start optimization useful on a Rastrigin landscape?',
      [
        'Rastrigin has many local minima, so different starts explore different basins',
        'Rastrigin is strictly convex',
        'Multi-start makes the function linear',
        'It reduces the dimension from 2D to 1D',
      ],
      0,
      'Local gradient methods can settle in nearby traps; multiple initializations increase the chance of finding the global minimum.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'On Convex bowl, run Gradient descent, Momentum, and Adam from (3, 2) and compare the Loss Plot.',
      'All three converge toward (0, 0) with f(0, 0) = 0, at different speeds and damping profiles.',
    ),
    ProcedureStep(
      'Switch to Saddle surface, tap near (0, 0) vs (1.5, 1.25), and press Run.',
      'Near the y-axis, iterates slide downhill endlessly (unbounded below); at (0, 0), gradient is 0 without being a minimum.',
    ),
    ProcedureStep(
      'Switch to Rosenbrock valley and compare Gradient descent vs Momentum vs Adam.',
      'Plain GD zig-zags slowly down the curved valley toward (1, 1), while Momentum/Adam navigate the canyon more smoothly.',
    ),
    ProcedureStep(
      'Switch to Many local minima (Rastrigin) and enable Compare 5 starting points.',
      'The 5 colored trajectories settle into different local basins with different final losses.',
    ),
    ProcedureStep(
      'Increase Learning rate alpha toward 0.5 on Convex bowl or Rosenbrock and press Run.',
      'Overshooting occurs and large steps can trigger Stopped: unstable or non-finite update.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For the convex bowl f(x, y) = 0.5*(x^2 + y^2), what is grad f(3, 2)?',
      ['(3, 2)', '(1.5, 1)', '(6, 4)', '(0, 0)'],
      0,
      'df/dx = x = 3 and df/dy = y = 2.',
    ),
    Question(
      'Why does the Saddle surface simulation warn that "gradient is zero" does not mean "minimum found"?',
      [
        'Because f(x, y) = x^2 - y^2 has grad f(0, 0) = (0, 0), yet f decreases along y',
        'Because the gradient is never zero anywhere',
        'Because Adam ignores the gradient',
        'Because x^2 - y^2 is convex',
      ],
      0,
      'A saddle has mixed-sign curvature (+2 along x, -2 along y), so (0, 0) is neither a min nor a max.',
    ),
    Question(
      'Where is the global minimum of the Rosenbrock function f(x, y) = (1 - x)^2 + 100*(y - x^2)^2?',
      ['(0, 0)', '(1, 1)', '(-1, 1)', '(1, 0)'],
      1,
      'Both squared terms vanish simultaneously at x = 1, y = 1^2 = 1, giving f(1, 1) = 0.',
    ),
    Question(
      'In Adam, why are m_t and v_t divided by (1 - beta_1^t) and (1 - beta_2^t)?',
      [
        'To reverse the gradient sign',
        'Bias correction: m_0 and v_0 start at 0, which otherwise biases early estimates toward zero',
        'To force the learning rate to 1',
        'To convert 2D gradients to 1D',
      ],
      1,
      'Especially for beta_2 = 0.999, early v_t values are tiny without dividing by 1 - beta_2^t.',
    ),
    Question(
      'What happens on the Rastrigin surface when you enable "Compare 5 starting points"?',
      [
        'All 5 runs always land at (0, 0)',
        'Different starting points can converge to different local minima with different final losses',
        'The surface becomes convex',
        'Only Adam can run',
      ],
      1,
      'Periodic cosine hills create a grid of local basins that trap nearby trajectories.',
    ),
    Question(
      'Why does Adam often require a different learning rate than plain GD on Rosenbrock?',
      [
        'Adam normalizes each coordinate by sqrt(v_hat) + eps, keeping step magnitudes bounded regardless of steep walls',
        'Adam ignores the y-coordinate',
        'Adam sets alpha = 0 automatically',
        'Rosenbrock has constant gradient',
      ],
      0,
      'Per-coordinate adaptive scaling prevents huge x/y wall gradients from exploding updates.',
    ),
    Question(
      'What causes an optimizer run to stop with "unstable or non-finite update"?',
      [
        'Learning rate is too small',
        'Updates overshoot steeply, growing beyond +/-1e6 or producing NaN/Infinity',
        'The global minimum was reached',
        'Max iterations was set to 500',
      ],
      1,
      'Excessive step sizes on steep/quartic regions amplify coordinates until they exceed safety bounds.',
    ),
    Question(
      'In Momentum (m_t = beta * m_{t-1} + grad f), what does beta = 0.9 accomplish?',
      [
        'Discards all previous gradients',
        'Accumulates consistent gradient directions while cancelling opposite-sign oscillations',
        'Squares the learning rate',
        'Forces the trajectory to stop at step 1',
      ],
      1,
      'Oscillating components across a canyon cancel out in the moving sum, while consistent downhill components build speed.',
    ),
    Question(
      'If a run reaches ||grad f|| <= 1e-5 on a non-convex surface, what can we conclude?',
      [
        'It is definitely the global minimum',
        'It reached a stationary point (could be a local minimum or saddle), not guaranteed global',
        'The function is convex',
        'The optimizer diverged',
      ],
      1,
      'First-order stationarity alone cannot certify global optimality on non-convex surfaces.',
    ),
    Question(
      'On the convex bowl f(x, y) = 0.5*(x^2 + y^2) with plain GD and alpha = 0.08 from (3, 2), what is (x_1, y_1)?',
      ['(2.76, 1.84)', '(3.24, 2.16)', '(2.92, 1.92)', '(0, 0)'],
      0,
      'x_1 = 3 - 0.08*3 = 2.76 and y_1 = 2 - 0.08*2 = 1.84.',
    ),
  ],
  references: [
    Reference(
      'Adam: A Method for Stochastic Optimization',
      'Diederik P. Kingma & Jimmy Ba (2015) — ICLR',
    ),
    Reference(
      'Convex Optimization',
      'Stephen Boyd & Lieven Vandenberghe — Cambridge University Press',
    ),
    Reference(
      'Why Momentum Really Works',
      'Gabriel Goh (2017) — Distill.pub',
    ),
  ],
);
