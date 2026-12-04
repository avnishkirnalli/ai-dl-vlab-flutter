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
  unlocks: ['SC-6', 'ML-9', 'DL-1', 'AI-4'],
  glossary: [
    GlossaryTerm('Convex Function', 'Bowl-shaped function where every local minimum is guaranteed to be a global minimum.'),
    GlossaryTerm('Saddle Point', 'Stationary point with zero gradient that curves upward in some directions and downward in others.'),
    GlossaryTerm('Rosenbrock Valley', 'Classic non-convex curved canyon test surface with slow gradient-descent progress.'),
    GlossaryTerm('Adam Optimizer', 'Adaptive Moment Estimation combining bias-corrected gradient mean and squared-gradient scaling.'),
  ],
  theory: [
    TheorySection(
      'Convexity vs Non-Convexity',
      'On a convex surface like f(x, y) = 0.5*(x^2 + y^2), every local minimum is a global minimum. Non-convex landscapes introduce curved valleys (Rosenbrock), saddle points (x^2 - y^2), and many local traps (Rastrigin).',
      equation: 'f(tx + (1-t)y) <= t*f(x) + (1-t)*f(y),   t in [0, 1]',
      equationCaption:
          'Convexity guarantees a single global basin; non-convexity makes initialization and step scaling critical.',
    ),
    TheorySection(
      'Gradient Descent, Momentum, and Adam',
      'Plain GD steps opposite the gradient. Momentum accumulates an exponential moving average of past gradients to damp oscillations in narrow valleys. Adam tracks both first (mean) and second (uncentered variance) moments with bias correction.',
      equation: 'm_hat = m_t/(1-b1^t),   v_hat = v_t/(1-b2^t),   theta_{t+1} = theta_t - alpha*m_hat/(sqrt(v_hat)+eps)',
      equationCaption:
          'Adam adapts per-coordinate step sizes, helping navigate steep walls and flat canyon floors.',
    ),
    TheorySection(
      'Saddle Points and Multi-Start Sensitivity',
      'A zero gradient (||grad f|| = 0) only implies a stationary point, not a minimum. On x^2 - y^2, the origin is a saddle; on Rastrigin, different starting points converge to different local minima.',
      equation: 'f(x, y) = x^2 - y^2  =>  grad f(0, 0) = (0, 0)',
      equationCaption:
          'Positive curvature in x (+2) and negative curvature in y (-2) create a saddle at (0, 0).',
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
