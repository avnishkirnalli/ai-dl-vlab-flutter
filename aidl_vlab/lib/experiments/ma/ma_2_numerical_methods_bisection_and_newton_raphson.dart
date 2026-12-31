import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ma_2_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ma2Simulation();

/// MA-2 — Independent experiment unit.
const Experiment ma2Experiment = Experiment(

  id: 2,
  code: 'MA-2',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-2-numerical-methods-bisection-and-newton-raphson',
  title: 'Numerical Methods: Bisection and Newton-Raphson',
  tagline: 'Bracket and tangent root-finding side by side',
  level: 'Beginner',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.functions_rounded,
  gradient: [Color(0xFF3949AB), Color(0xFF1A237E)],
  aim: 'Compare bracketed Bisection and tangent-based Newton-Raphson root finding across smooth and pathological equations.',
  outcomes: [
    'Apply sign-change bracketing in Bisection and analyze its linear halving convergence',
    'Trace Newton-Raphson tangent steps and explain quadratic convergence',
    'Diagnose root-finding failures: zero derivative, 2-cycles, and floating-point floor',
  ],
  prerequisites: [],
  unlocks: ['MA-3'],
  glossary: [
    GlossaryTerm('Bracketing Interval', 'Closed interval [a,b] where f(a) and f(b) have opposite signs, guaranteeing a root for continuous f.'),
    GlossaryTerm('Newton-Raphson Step', 'Iterative update x_{n+1} = x_n - f(x_n)/f\'(x_n) using the tangent intercept.'),
    GlossaryTerm('Quadratic Convergence', 'Error shrinks roughly proportionally to the square of the previous error near a simple root.'),
    GlossaryTerm('Machine Epsilon', 'Smallest floating-point step (~2.2e-16 in IEEE-754 double) limiting achievable root tolerance.'),
  ],
  theory: [
    TheorySection(
      '1. Iteration and error',
      'Many equations cannot be solved with a formula. A numerical method builds a sequence x₀, x₁, x₂, … approaching a root r where f(r) = 0. The error after n steps is eₙ = |xₙ − r|. We stop when |xₙ₊₁ − xₙ| < tol or |f(xₙ)| < tol.',
    ),
    TheorySection(
      '2. Bisection',
      'Bisection needs a continuous function and an interval [a, b] with f(a)·f(b) < 0. By the Intermediate Value Theorem a root lies inside. Each step takes the midpoint and keeps the half preserving the sign change. Bisection is slow but certain (linear convergence).',
      equation: 'c = (a + b)/2,   widthₙ = (b − a)/2ⁿ,   n ≥ log₂((b − a)/ε)',
      diagramId: 'ma2-fig1',
    ),
    TheorySection(
      '3. Newton-Raphson',
      'Newton-Raphson replaces the curve by its tangent line at xₙ and jumps to where that line crosses the x-axis. Near a simple root, the error roughly squares each step (quadratic convergence), roughly doubling correct decimal digits per iteration.',
      equation: 'xₙ₊₁ = xₙ − f(xₙ) / f′(xₙ),   eₙ₊₁ ≈ (f″(r)/(2f′(r))) · eₙ²',
      diagramId: 'ma2-fig2',
    ),
    TheorySection(
      '4. Comparison',
      '• Needs: Bisection needs a sign-change bracket; Newton needs f′ and a start point.\n• Convergence: Bisection is linear (halves error); Newton is quadratic near a simple root.\n• Guarantee: Bisection is guaranteed for continuous f; Newton depends on starting point.\n• Cost: Bisection evaluates f once; Newton evaluates both f and f′.',
    ),
    TheorySection(
      '5. Failure cases for Newton-Raphson',
      '• Zero derivative: f′(xₙ) = 0 makes the tangent horizontal (division by zero).\n• Cycling: x³ − 2x + 2 from x₀ = 0 alternates 0, 1, 0, 1, …\n• Divergence: starting near a flat region sends iterates far away.\n• Repeated roots: f′(r) = 0 slows convergence from quadratic to linear.',
    ),
    TheorySection(
      'Assumptions and limitations',
      '• Bisection requires continuity and a sign change; it cannot detect tangential roots that do not cross zero.\n• IEEE-754 double precision limits tolerance to about 2.2 × 10⁻¹⁶, where the error curve flattens.',
    ),
    TheorySection(
      'Applications',
      '• Computing square roots and transcendental functions in software and hardware.\n• Solving engineering design equations without closed forms.\n• Second-order optimization: applying Newton’s method to f′ finds stationary points (MA-5).',
    ),
    TheorySection(
      'Worked example',
      'Solve x² − 2 = 0 (√2 ≈ 1.414214):\n• Newton from x₀ = 1: x₁ = 1.500000, x₂ = 1.416667, x₃ = 1.414216, x₄ = 1.414214 (6 digits in 4 steps).\n• Bisection on [1, 2]: after 4 steps bracket is [1.375, 1.4375] (width 0.0625).',
    ),
  ],
  preTest: [
    Question(
      'What condition must f(a) and f(b) satisfy to start the Bisection method on [a, b]?',
      [
        'f(a) + f(b) = 0',
        'f(a) * f(b) < 0 (opposite signs)',
        'f\'(a) = f\'(b)',
        'f(a) > 0 and f(b) > 0',
      ],
      1,
      'Opposite signs guarantee a sign change and, by the Intermediate Value Theorem, at least one root for continuous f.',
    ),
    Question(
      'What is the geometric meaning of one Newton-Raphson step x_{n+1} = x_n - f(x_n)/f\'(x_n)?',
      [
        'The midpoint of [a, b]',
        'The x-intercept of the tangent line to f at x_n',
        'The minimum of f(x) near x_n',
        'The average of x_n and x_{n-1}',
      ],
      1,
      'Setting the tangent y = f(x_n) + f\'(x_n)(x - x_n) equal to 0 yields x = x_n - f(x_n)/f\'(x_n).',
    ),
    Question(
      'After n iterations of Bisection on [a, b], what is the width of the remaining bracket?',
      [
        '(b - a) / n',
        '(b - a) / n^2',
        '(b - a) / 2^n',
        '(b - a) * 2^n',
      ],
      2,
      'Each iteration halves the interval width, so after n steps the width is (b - a)/2^n.',
    ),
    Question(
      'When does a single Newton-Raphson step immediately fail with division by zero?',
      [
        'When f(x_n) = 0',
        'When f\'(x_n) = 0 (horizontal tangent)',
        'When x_n < 0',
        'When f(x_n) > 1',
      ],
      1,
      'A horizontal tangent never crosses the x-axis, and dividing by f\'(x_n) = 0 is undefined.',
    ),
    Question(
      'If a method has quadratic convergence, what happens to the number of correct digits each step near a simple root?',
      [
        'It increases by 1 digit every 3 steps',
        'It stays constant',
        'It roughly doubles each step',
        'It decreases by half',
      ],
      2,
      'Because |e_{n+1}| <= C * |e_n|^2, -log10(|e_{n+1}|) roughly doubles each iteration.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Keep the default equation x^2 - 2 = 0 with [a, b] = [1, 2], x0 = 1, and press Step 4 times.',
      'Newton-Raphson reaches ~6 correct digits by step 4, while Bisection has only narrowed the interval width to 0.0625.',
    ),
    ProcedureStep(
      'Inspect the Error Convergence plot (02) in Both mode.',
      'Bisection forms a straight diagonal line (linear convergence), while Newton-Raphson curves sharply downward (quadratic convergence).',
    ),
    ProcedureStep(
      'Select x^3 - 2x + 2 = 0 (cycling) and step through Newton-Raphson vs Bisection.',
      'From x0 = 0, Newton-Raphson bounces 0 -> 1 -> 0 -> 1 and stops with Failed: cycling, while Bisection on [-2.5, 0] converges.',
    ),
    ProcedureStep(
      'Test x^2 - 2 = 0 from x0 = 0 (zero derivative) and (x - 1)^2 = 0 (repeated root).',
      'x0 = 0 triggers Failed: zero derivative; (x - 1)^2 = 0 triggers Cannot start: no sign change for Bisection and linear convergence for Newton.',
    ),
    ProcedureStep(
      'Drag the Tolerance slider to 1e-16 on x^2 - 2 = 0 and tap the graph to test different x0 values.',
      'The error curve flattens near ~2.2e-16 (double-precision hardware floor), and tapping the graph updates x0 immediately.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For f(x) = x^2 - 2 starting at x_0 = 1, what is x_1 in Newton-Raphson?',
      ['1.25', '1.414', '1.5', '2.0'],
      2,
      'f(1) = -1 and f\'(1) = 2, so x_1 = 1 - (-1)/2 = 1.5.',
    ),
    Question(
      'Why does Bisection fail to start on f(x) = (x - 1)^2 over [0, 2]?',
      [
        'f is not continuous on [0, 2]',
        'f(0) = 1 and f(2) = 1 have the same sign, so there is no sign change',
        'The derivative is infinite at x = 1',
        'The root is complex',
      ],
      1,
      'The parabola touches 0 at x = 1 without crossing the axis, so f(0)*f(2) > 0.',
    ),
    Question(
      'What happens to Newton-Raphson on f(x) = (x - 1)^2 starting from x_0 = 3?',
      [
        'It diverges to infinity',
        'It cycles between 3 and -3',
        'It converges, but only linearly because f\'(1) = 0',
        'It finds the root in exactly 1 step',
      ],
      2,
      'At a root of multiplicity 2, Newton-Raphson reduces to x_{n+1} - 1 = (x_n - 1)/2, which is linear convergence.',
    ),
    Question(
      'For f(x) = x^3 - 2x + 2 starting at x_0 = 0, what do the Newton-Raphson iterates do?',
      [
        'Converge monotonically to -1.769',
        'Cycle endlessly between 0 and 1',
        'Stop immediately due to zero derivative',
        'Jump to +infinity in 2 steps',
      ],
      1,
      'At x=0, f(0)=2, f\'(0)=-2 -> x_1=1. At x=1, f(1)=1, f\'(1)=1 -> x_2=0, forming a 2-cycle.',
    ),
    Question(
      'On the log10(error) vs iteration plot, what shape characterizes linear convergence like Bisection?',
      [
        'A horizontal flat line at 1e0',
        'A straight line with negative slope',
        'A downward-opening parabola dropping twice as fast each step',
        'A vertical asymptote at n = 1',
      ],
      1,
      'Each step multiplies error by ~0.5, so log10(error) decreases by a constant ~0.301 per step (a straight line).',
    ),
    Question(
      'Why does the error plot flatten near 2.2e-16 when tolerance is set to 1e-16?',
      [
        'Bisection has a hard limit of 10 iterations',
        'IEEE-754 64-bit floating-point numbers only have ~15-17 decimal digits of precision',
        'Newton-Raphson stops dividing when error < 1e-10',
        'The derivative becomes zero near every root',
      ],
      1,
      'Double-precision machine epsilon (~2.22e-16) is the smallest representable relative spacing near 1.',
    ),
    Question(
      'Which method is guaranteed to converge for any continuous f on [a, b] with f(a)*f(b) < 0?',
      [
        'Newton-Raphson only',
        'Bisection only',
        'Neither method',
        'Both methods always converge',
      ],
      1,
      'Bisection is unconditionally convergent when a sign-change bracket exists, whereas Newton-Raphson can cycle or diverge.',
    ),
    Question(
      'How many Bisection steps are needed to reduce an initial bracket of width 1.0 below 10^-3?',
      ['3 steps', '5 steps', '10 steps', '100 steps'],
      2,
      '2^-10 = 1/1024 < 10^-3, whereas 2^-9 = 1/512 > 10^-3.',
    ),
    Question(
      'In f(x) = x^3 - x - 1 starting at x_0 = 0.5, why does x_1 jump far to the left?',
      [
        'f(0.5) is infinite',
        'x_0 = 0.5 is near a local extremum where f\'(x) is small, making -f(x)/f\'(x) large',
        'The root is negative',
        'Bisection interfered with the step',
      ],
      1,
      'Near a flat spot where f\'(x) is close to 0, dividing by a tiny slope shoots the tangent intercept far away.',
    ),
    Question(
      'Which combination gives the best practical root-finding strategy?',
      [
        'Use Bisection alone for 1000 iterations',
        'Use Newton-Raphson safeguarded by a Bisection bracket',
        'Always set x_0 = 0 regardless of the function',
        'Ignore f\'(x) and use a constant slope of 1',
      ],
      1,
      'Hybrid/safeguarded methods (like Brent or bracketed Newton) combine Bisection\'s reliability with Newton\'s quadratic speed.',
    ),
  ],
  references: [
    Reference(
      'Numerical Analysis (10th ed.)',
      'Richard L. Burden, J. Douglas Faires & Annette M. Burden — Cengage',
    ),
    Reference(
      'Numerical Recipes: The Art of Scientific Computing',
      'William H. Press et al. — Cambridge University Press',
    ),
    Reference(
      'Scientific Computing: An Introductory Survey',
      'Michael T. Heath — SIAM',
    ),
  ],
);
