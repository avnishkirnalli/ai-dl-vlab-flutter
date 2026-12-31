import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ma_6_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ma6Simulation();

/// MA-6 — Independent experiment unit.
/// Aligned to website `ma6` (Backpropagation: The Chain Rule on a Computational Graph).
const Experiment ma6Experiment = Experiment(
  id: 6,
  code: 'MA-6',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-6-singular-value-decomposition-and-matrix-calculus',
  title: 'Backpropagation: The Chain Rule on a Computational Graph',
  tagline: 'Trace forward values and backward gradients ∂L/∂·',
  level: 'Intermediate',
  topic: 'Mathematics',
  minutes: 25,
  icon: Icons.view_module_rounded,
  gradient: [Color(0xFF3949AB), Color(0xFF1A237E)],
  aim: 'To understand how backpropagation uses the multivariable chain rule on a computational graph to compute exact parameter gradients in one forward pass and one backward pass.',
  outcomes: [
    'Represent a composite mathematical expression or neural layer as a directed computational graph.',
    'Execute a forward pass to compute intermediate node values and the scalar loss.',
    'Compute local derivatives for addition, multiplication, and squaring/activation gates.',
    'Propagate upstream gradients backward using the chain rule (downstream = upstream × local).',
    'Explain why reverse-mode automatic differentiation is much faster than finite differences for many parameters.',
  ],
  prerequisites: ['MA-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Computational Graph', 'Directed acyclic graph where each node performs one elementary operation (+, ×, ·², activation).'),
    GlossaryTerm('Upstream Gradient', 'Incoming gradient ∂L/∂out flowing backward into a gate from the loss side.'),
    GlossaryTerm('Local Derivative', 'Gate derivative ∂out/∂in evaluated using cached forward values.'),
    GlossaryTerm('Reverse-Mode AD', 'Backpropagation sweep computing gradients for all parameters in one forward + one backward pass.'),
  ],
  theory: [
    TheorySection(
      '1. Computational graphs: breaking functions into simple gates',
      'A neural network loss is a deeply nested composition of simple operations. A computational graph turns that nested formula into a directed acyclic graph (DAG) where each node performs one elementary operation: addition (+), multiplication (×), squaring (·²), or an activation function.\n\nConsider a single linear neuron with squared error loss: u = w · x, z = u + b, e = z − y, and L = e². Instead of differentiating L(w, b) = (w·x + b − y)² all at once in our heads, we evaluate it one gate at a time.',
      equation: 'u = w · x,   z = u + b,   e = z − y,   L = e²',
      diagramId: 'ma6-fig1',
    ),
    TheorySection(
      '2. Forward pass and backward pass (local × upstream)',
      'Forward pass (left → right): Starting from inputs (x, w, b, y), compute each node’s value and store it in memory. We need these intermediate values later to evaluate local derivatives.\n\nBackward pass (right → left): Start at the scalar loss L with ∂L/∂L = 1. At every gate, multiply the incoming upstream gradient (∂L/∂out) by the gate’s local derivative (∂out/∂in) to get the downstream gradient (∂L/∂in).',
      equation: '∂L/∂in = (∂L/∂out) × (∂out/∂in)',
      equationCaption: 'Downstream gradient = Upstream gradient × Local derivative.',
    ),
    TheorySection(
      '3. Common gate rules and branching',
      'Addition (z = a + b): ∂z/∂a = 1, ∂z/∂b = 1 — distributes upstream gradient equally to both branches.\nMultiplication (z = a · b): ∂z/∂a = b, ∂z/∂b = a — swaps the other input as the local multiplier.\nSquare (L = e²): ∂L/∂e = 2e — scales upstream gradient by 2e.\nReLU (a = max(0, z)): 1 if z > 0 else 0 — passes gradient if active; blocks if z ≤ 0.\n\nIf a variable feeds into multiple branches in the forward pass, the multivariable chain rule says its total gradient in the backward pass is the sum of the gradients arriving from each branch.',
    ),
    TheorySection(
      '4. Why reverse-mode beats numerical differentiation',
      'Approximating ∂L/∂wᵢ by finite differences (L(w + h) − L(w)) / h requires one full forward pass per parameter. For a network with 1 million weights, that takes 1 million forward passes.\n\nBackpropagation (reverse-mode automatic differentiation) computes ∂L/∂wᵢ for all weights simultaneously in a single forward pass plus a single backward pass (roughly 2× the cost of one forward pass).',
    ),
    TheorySection(
      'Assumptions and limitations',
      'Every gate must be differentiable (or have a useful subgradient such as ReLU at 0) so local derivatives exist. Storing intermediate forward activations consumes memory proportional to network depth and batch size. Very deep chains of small local derivatives (< 1) can cause vanishing gradients, while large multipliers (> 1) can cause exploding gradients.',
    ),
    TheorySection(
      'Applications',
      'Training multilayer perceptrons, CNNs, and Transformers (DL-2, DL-3, SC-4); automatic differentiation frameworks such as PyTorch autograd and TensorFlow GradientTape; and sensitivity analysis and physics-informed optimization.',
    ),
    TheorySection(
      'Worked example',
      'Let x = 2, w = 1.5, b = 0.5, and target y = 5.\nForward pass: u = 1.5 × 2 = 3.0; z = 3.0 + 0.5 = 3.5; e = 3.5 − 5 = −1.5; L = (−1.5)² = 2.25.\nBackward pass: ∂L/∂L = 1, ∂L/∂e = 2(−1.5) = −3.0, ∂L/∂z = −3.0, ∂L/∂u = −3.0, ∂L/∂b = −3.0, ∂L/∂w = −3.0 × 2 = −6.0.\nGradient step (η = 0.1): w_new = 1.5 − 0.1(−6.0) = 2.1, b_new = 0.5 − 0.1(−3.0) = 0.8. New prediction z_new = 5.0, reducing loss from 2.25 to 0.00!',
      equation: 'w_new = 2.1,   b_new = 0.8,   L_new = 0.00',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start in "2. Forward + Backward" mode with default values x = 2.0, w = 1.5, b = 0.5, y = 5.0.',
      'Verify the forward pass produces u = 3.0, z = 3.5, e = −1.5, and L = 2.25.',
    ),
    ProcedureStep(
      'Toggle to "1. Forward Only" and compute ∂L/∂e, ∂L/∂z, ∂L/∂b, and ∂L/∂w by hand.',
      'Switch back to "2. Forward + Backward" to check your answers against the graph and Chain Rule Breakdown card.',
    ),
    ProcedureStep(
      'Adjust Input x and watch how ∂L/∂w scales directly with x at the multiplication gate.',
      'Confirm that setting x = 0 blocks any gradient from reaching w while b still receives ∂L/∂z.',
    ),
    ProcedureStep(
      'Tap "Apply 1 GD Step" repeatedly with η = 0.08.',
      'Observe Prediction z moving toward Target y = 5.0 and the Loss History dropping toward 0.',
    ),
    ProcedureStep(
      'Experiment with a larger step size (η = 0.20) and tap Reset to compare convergence speed.',
      'Note how overly large steps can overshoot the minimum on quadratic loss.',
    ),
  ],
  preTest: [
    Question(
      'Which calculus rule allows backpropagation to compute gradients across composed layers?',
      ['Product rule only', 'Chain rule', 'L’Hôpital’s rule', 'Integration by parts'],
      1,
      'Backpropagation applies the multivariable chain rule gate by gate.',
    ),
    Question(
      'In a computational graph, what does the forward pass compute?',
      [
        'Parameter updates',
        'Only the gradients',
        'Intermediate node values and the scalar loss',
        'The Hessian matrix',
      ],
      2,
      'The forward pass evaluates each gate left-to-right and stores values needed for the backward pass.',
    ),
    Question(
      'In what direction do gradients flow during backpropagation?',
      [
        'From inputs to loss',
        'From loss back toward inputs and parameters',
        'Randomly across nodes',
        'Only between adjacent inputs',
      ],
      1,
      'Reverse-mode differentiation starts at ∂L/∂L = 1 and propagates backward to every parameter.',
    ),
    Question(
      'If z = a + b and upstream gradient ∂L/∂z = 4, what is ∂L/∂a?',
      ['1', '2', '4', '0'],
      2,
      'An addition gate has local derivative ∂z/∂a = 1, so ∂L/∂a = 4 × 1 = 4.',
    ),
    Question(
      'If L = e² and e = −3, what is ∂L/∂e?',
      ['9', '−6', '6', '−3'],
      1,
      '∂(e²)/∂e = 2e = 2(−3) = −6.',
    ),
  ],
  postTest: [
    Question(
      'At any gate with output out = f(in), how is the downstream gradient computed?',
      [
        'Upstream gradient + local derivative',
        'Upstream gradient × local derivative',
        'Upstream gradient ÷ local derivative',
        'Local derivative − upstream gradient',
      ],
      1,
      'By the chain rule, ∂L/∂in = (∂L/∂out) · (∂out/∂in).',
    ),
    Question(
      'For a multiplication gate u = w · x, what is the local derivative ∂u/∂w?',
      ['w', '1', 'x', 'w + x'],
      2,
      'Differentiating w·x with respect to w leaves the other factor x.',
    ),
    Question(
      'Let x = 2, w = 1.5, b = 0.5, y = 5, and L = (w·x + b − y)². What is L?',
      ['1.5', '2.25', '3.5', '−1.5'],
      1,
      'z = 1.5(2) + 0.5 = 3.5, e = 3.5 − 5 = −1.5, L = (−1.5)² = 2.25.',
    ),
    Question(
      'In the same example (x = 2, w = 1.5, b = 0.5, y = 5), what is ∂L/∂b?',
      ['−3.0', '−6.0', '3.0', '1.0'],
      0,
      '∂L/∂e = 2(−1.5) = −3.0, and ∂e/∂z = ∂z/∂b = 1, so ∂L/∂b = −3.0.',
    ),
    Question(
      'In the same example (x = 2, w = 1.5, b = 0.5, y = 5), what is ∂L/∂w?',
      ['−3.0', '−6.0', '6.0', '−1.5'],
      1,
      '∂L/∂w = (∂L/∂u) · (∂u/∂w) = (−3.0) · x = (−3.0) · 2 = −6.0.',
    ),
    Question(
      'What happens to gradients when a variable branches to two downstream nodes in the forward pass?',
      [
        'Only the larger gradient is kept',
        'The incoming gradients are multiplied together',
        'The incoming gradients from both branches are summed',
        'The gradient becomes zero',
      ],
      2,
      'By the multivariable chain rule, gradients from multiple paths add at a fan-out node.',
    ),
    Question(
      'For a ReLU gate a = max(0, z) with z = −2 and upstream gradient ∂L/∂a = 5, what is ∂L/∂z?',
      ['5', '−2', '0', '1'],
      2,
      'Since z ≤ 0, the local derivative of ReLU is 0, so the gradient is blocked.',
    ),
    Question(
      'Why is reverse-mode backpropagation preferred over finite differences for a 1-million-parameter network?',
      [
        'It needs 1 million forward passes',
        'It computes all 1 million gradients in one forward + one backward pass',
        'It avoids storing any intermediate values',
        'It guarantees global convexity',
      ],
      1,
      'Reverse-mode AD computes exact gradients for all weights in O(1) forward+backward sweeps.',
    ),
    Question(
      'If x = 3, w = 2, b = 1, y = 4, L = (w·x + b − y)², and learning rate η = 0.1, what is w_new after one step?',
      ['w_new = 0.2', 'w_new = 3.8', 'w_new = 1.4', 'w_new = 2.6'],
      0,
      'z = 7, e = 3, ∂L/∂e = 6, ∂L/∂w = 6 × 3 = 18; w_new = 2 − 0.1(18) = 0.2.',
    ),
    Question(
      'Why can very deep chains of gates with local derivatives < 1 cause vanishing gradients?',
      [
        'Because additions increase exponentially',
        'Because multiplying many numbers < 1 shrinks the gradient exponentially toward 0',
        'Because the forward pass stops early',
        'Because the learning rate becomes negative',
      ],
      1,
      'Repeatedly multiplying local derivatives smaller than 1 causes the product to decay exponentially.',
    ),
  ],
  references: [
    Reference(
      'An overview of gradient descent optimization algorithms',
      'Ruder, S. (2016) — arXiv:1609.04747',
    ),
    Reference(
      'Convex Optimization',
      'Boyd, S., and Vandenberghe, L. (2004) — Cambridge University Press',
    ),
    Reference(
      'Introduction to Linear Algebra',
      'Strang, G. — Wellesley-Cambridge Press',
    ),
    Reference(
      'Learning representations by back-propagating errors',
      'Rumelhart, D. E., Hinton, G. E., and Williams, R. J. (1986) — Nature, 323(6088), 533–536',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
