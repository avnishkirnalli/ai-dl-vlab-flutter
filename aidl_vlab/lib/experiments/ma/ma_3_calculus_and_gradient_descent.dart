import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ma_3_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ma3Simulation();

/// MA-3 — Independent experiment unit.
const Experiment ma3Experiment = Experiment(

  id: 3,
  code: 'MA-3',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-3-calculus-and-gradient-descent',
  title: 'Calculus and Gradient Descent',
  tagline: 'Follow slopes and momentum down a quartic well',
  level: 'Beginner',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.trending_down_rounded,
  gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  aim: 'Explore 1D gradient descent with Polyak momentum on a quartic double-well objective exhibiting a ridge, local trap, and global minimum.',
  outcomes: [
    'Predict descent direction and step size from f\'(x) and learning rate eta',
    'Observe how momentum beta escapes shallow local minima',
    'Verify the curvature stability limit eta < 2/L for smooth convergence',
  ],
  prerequisites: ['MA-2'],
  unlocks: ['MA-5', 'MA-6', 'ST-1', 'ST-8', 'SC-2', 'SC-4', 'DL-1', 'DL-2', 'AI-5'],
  glossary: [
    GlossaryTerm('Gradient', 'Derivative f\'(x) measuring slope; gradient descent moves opposite to it.'),
    GlossaryTerm('Learning Rate (eta)', 'Step-size multiplier controlling convergence speed vs oscillation or divergence.'),
    GlossaryTerm('Polyak Momentum', 'Velocity accumulation v_{k+1} = beta*v_k - eta*f\'(x_k) that smooths oscillations and crosses ridges.'),
    GlossaryTerm('Local Minimum', 'Point with zero slope and positive curvature whose value is higher than the global minimum.'),
  ],
  theory: [
    TheorySection(
      'Derivatives and the Gradient Descent Rule',
      'For a differentiable 1D objective f(x), the derivative f\'(x) gives the instantaneous slope. Moving opposite to the slope (-f\'(x)) guarantees local decrease for sufficiently small learning rate eta > 0.',
      equation: 'x_{k+1} = x_k - eta * f\'(x_k)',
      equationCaption:
          'For f(x) = x^4/4 - x^2 + 0.3x, f\'(x) = x^3 - 2x + 0.3 and f\'\'(x) = 3x^2 - 2.',
    ),
    TheorySection(
      'Curvature and the Stability Limit (2/L)',
      'Near a local minimum with second derivative L = f\'\'(x) > 0, the quadratic approximation gives x_{k+1} - x* ~ (1 - eta*L)(x_k - x*). Stability requires |1 - eta*L| < 1, i.e., 0 < eta < 2/L.',
      equation: '0 < eta < 2 / f\'\'(x*)',
      equationCaption:
          'At the global min (-1.484), f\'\' ~ 4.61 so eta < 0.434. At the local min (1.332), f\'\' ~ 3.32 so eta < 0.602.',
    ),
    TheorySection(
      'Non-Convex Landscapes and Polyak Momentum',
      'Our quartic double-well has three critical points (f\'(x) = 0): a global minimum (-1.484, f = -1.435), a local maximum ridge (0.152, f = 0.023), and a local minimum trap (1.332, f = -0.588). Polyak momentum accumulates velocity to roll over shallow ridges.',
      equation: 'v_{k+1} = beta * v_k - eta * f\'(x_k),   x_{k+1} = x_k + v_{k+1}',
      equationCaption:
          'With beta = 0.85, accumulated momentum can carry the iterate out of the right trap and over x ~ 0.152.',
    ),
  ],
  preTest: [
    Question(
      'In 1D gradient descent x_{k+1} = x_k - eta * f\'(x_k), if f\'(x_k) < 0 and eta > 0, which way does x_{k+1} move?',
      [
        'Left (x_{k+1} < x_k)',
        'Right (x_{k+1} > x_k)',
        'It stays at x_k',
        'It jumps to x = 0',
      ],
      1,
      'Subtracting a negative quantity (eta * f\'(x_k) < 0) adds a positive step, moving right (downhill).',
    ),
    Question(
      'What is the derivative f\'(x) of f(x) = x^4/4 - x^2 + 0.3x?',
      [
        'x^3 - 2x + 0.3',
        '4x^3 - 2x + 0.3',
        'x^3 - x + 0.3',
        '3x^2 - 2',
      ],
      0,
      'Differentiating term-by-term gives (4x^3)/4 - 2x + 0.3 = x^3 - 2x + 0.3.',
    ),
    Question(
      'If f\'(x*) = 0 and f\'\'(x*) < 0, what kind of critical point is x*?',
      [
        'A strict local minimum',
        'A local maximum (hilltop/ridge)',
        'A global minimum',
        'A point where the gradient is infinite',
      ],
      1,
      'Negative second derivative f\'\'(x*) < 0 indicates downward concavity, so x* is a local maximum.',
    ),
    Question(
      'Near a minimum with curvature L = f\'\'(x*) > 0, what happens if eta > 2/L?',
      [
        'Convergence becomes twice as fast',
        'Updates overshoot and diverge',
        'Momentum automatically becomes zero',
        'The function becomes linear',
      ],
      1,
      'When eta > 2/L, |1 - eta*L| > 1, so errors grow exponentially instead of shrinking.',
    ),
    Question(
      'What does Polyak momentum beta in (0, 1) add to standard gradient descent?',
      [
        'A random Gaussian noise term',
        'A fraction of the previous velocity vector v_k',
        'An exact second-derivative Hessian inverse',
        'A hard clamp at x = 0',
      ],
      1,
      'v_{k+1} = beta*v_k - eta*f\'(x_k) retains inertia from past steps.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select the Worked Example: Local Min Trap scenario (x0 = 1.0, eta = 0.1, beta = 0) and press Play.',
      'The ball rolls right into the local minimum trap at x ~ 1.332 (f ~ -0.588) and stalls there.',
    ),
    ProcedureStep(
      'Switch to Worked Example: Global Minimum (x0 = -0.5, eta = 0.1, beta = 0) or tap left of x = 0.152 on the graph.',
      'Starting left of the ridge rolls smoothly down into the true global minimum at x ~ -1.484 (f ~ -1.435).',
    ),
    ProcedureStep(
      'Select Momentum Escapes the Trap (x0 = 1.0, eta = 0.08, beta = 0.85) and watch both plots.',
      'Loss temporarily rises as velocity carries the ball over the ridge at x ~ 0.152 before settling into the global minimum.',
    ),
    ProcedureStep(
      'Test Unstable: Exceeds 2/L Limit (x0 = 1.0, eta = 0.72, beta = 0) and observe the warning banner.',
      'Because eta = 0.72 > 2/L ~ 0.602, updates overshoot wildly and diverge.',
    ),
    ProcedureStep(
      'Select Unstable Peak (x0 = 0.152, eta = 0.1, beta = 0) and Small Learning Rate (eta = 0.015).',
      'At x0 = 0.152, f\' ~ 0 stalls gradient descent on a maximum; at eta = 0.015, progress crawls slowly.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'Starting plain gradient descent (beta = 0, eta = 0.1) at x_0 = 1.0 on f(x) = x^4/4 - x^2 + 0.3x, where does it converge?',
      [
        'Global minimum at x ~ -1.484',
        'Local minimum trap at x ~ 1.332',
        'Local maximum at x ~ 0.152',
        'It diverges to infinity',
      ],
      1,
      'At x_0 = 1.0, f\'(1) = -0.7 < 0, so the iterate moves right into the basin of the local minimum at x ~ 1.332.',
    ),
    Question(
      'At the global minimum x* ~ -1.484, f\'\'(x*) ~ 4.61. What is the maximum stable learning rate 2/L for plain gradient descent?',
      ['~ 0.100', '~ 0.217', '~ 0.434', '~ 2.305'],
      2,
      '2 / L = 2 / 4.61 ~ 0.434.',
    ),
    Question(
      'Why does plain gradient descent stall if initialized exactly at x_0 = 0.152?',
      [
        'The learning rate becomes negative',
        'f\'(0.152) ~ 0, so the gradient step -eta*f\'(x_0) is virtually zero even though it is a local maximum',
        'The second derivative is zero',
        'f(0.152) is undefined',
      ],
      1,
      'First-order gradient descent only checks f\'(x) = 0 and cannot distinguish a local maximum from a minimum.',
    ),
    Question(
      'In the Momentum Escapes the Trap scenario (x_0 = 1.0, eta = 0.08, beta = 0.85), why does the loss plot briefly go UP before reaching -1.435?',
      [
        'Because eta is negative',
        'Accumulated velocity pushes the iterate uphill over the ridge at x ~ 0.152 into the deeper global basin',
        'Numerical rounding error in IEEE-754',
        'The derivative changes sign at x = 1.0',
      ],
      1,
      'Crossing the barrier at f(0.152) ~ 0.023 requires temporarily climbing uphill using stored momentum.',
    ),
    Question(
      'If x_k = 1.0, f\'(1.0) = -0.7, eta = 0.1, and beta = 0, what is x_{k+1}?',
      ['0.93', '1.07', '1.70', '0.30'],
      1,
      'x_{k+1} = 1.0 - 0.1 * (-0.7) = 1.07.',
    ),
    Question(
      'What happens when eta = 0.72 at x_0 = 1.0 with beta = 0?',
      [
        'It converges twice as fast to 1.332',
        'It exceeds the local stability limit 2/L ~ 0.602, overshoots, and diverges',
        'It smoothly reaches -1.484',
        'It stops at x = 0.152',
      ],
      1,
      'Overshooting across the quartic walls causes |f\'(x)| to grow cubically, leading to rapid divergence.',
    ),
    Question(
      'Which second-derivative test condition confirms that x* is a strict local minimum (when f\'(x*) = 0)?',
      ['f\'\'(x*) = 0', 'f\'\'(x*) < 0', 'f\'\'(x*) > 0', 'f(x*) > 0'],
      2,
      'Positive curvature f\'\'(x*) > 0 means the function curves upward like a bowl at x*.',
    ),
    Question(
      'With Polyak momentum v_{k+1} = 0.8 * v_k - 0.1 * f\'(x_k), if v_k = -0.5 and f\'(x_k) = 1.0, what is v_{k+1}?',
      ['-0.50', '-0.30', '-0.40', '+0.30'],
      0,
      'v_{k+1} = 0.8*(-0.5) - 0.1*(1.0) = -0.40 - 0.10 = -0.50.',
    ),
    Question(
      'What is the main trade-off of choosing a very small learning rate such as eta = 0.015?',
      [
        'It always diverges',
        'It is stable, but requires many iterations to crawl to the minimum',
        'It automatically finds the global minimum from anywhere',
        'It reverses the sign of the gradient',
      ],
      1,
      'Small eta avoids overshooting but makes tiny progress per step.',
    ),
    Question(
      'On the quartic landscape f(x) = x^4/4 - x^2 + 0.3x, how much lower is the global minimum than the local minimum?',
      [
        'Both have the exact same value',
        'Global min (-1.435) is ~0.847 lower than the local min (-0.588)',
        'Local min is lower than the global min',
        'Global min is at f = 0.023',
      ],
      1,
      '-0.588 - (-1.435) = 0.847.',
    ),
  ],
  references: [
    Reference(
      'An Overview of Gradient Descent Optimization Algorithms',
      'Sebastian Ruder (2016) — arXiv:1609.04747',
    ),
    Reference(
      'Some Methods of Speeding Up the Convergence of Iteration Methods',
      'Boris T. Polyak (1964) — USSR Computational Mathematics',
    ),
    Reference(
      'Convex Optimization',
      'Stephen Boyd & Lieven Vandenberghe — Cambridge University Press',
    ),
  ],
);
