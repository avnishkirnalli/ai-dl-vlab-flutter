import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'sc_3_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Sc3Simulation();

/// SC-3 — Independent experiment unit.
const Experiment sc3Experiment = Experiment(
  id: 18,
  code: 'SC-3',
  stage: StageId.sc,
  simStatus: SimStatus.live,
  slug: 'sc-3-hebbian-learning-and-adaline-delta-rule',
  title: 'Hebbian Learning and ADALINE Delta Rule',
  tagline: 'Perceptron rule vs ADALINE LMS error minimization',
  level: 'Intermediate',
  topic: 'Soft Computing',
  minutes: 20,
  icon: Icons.device_hub_rounded,
  gradient: [Color(0xFFF4511E), Color(0xFFBF360C)],
  aim: 'Train and compare the Perceptron learning rule against the ADALINE Widrow-Hoff delta rule on a 2D linearly separable dataset.',
  outcomes: [
    'Contrast Perceptron hard-threshold updates with ADALINE continuous linear error',
    'Interpret the evolving 2D linear decision boundary w1*x1 + w2*x2 + b = 0',
    'Observe how learning rate eta controls convergence speed and stability',
  ],
  prerequisites: ['MA-1', 'SC-2'],
  unlocks: ['SC-4', 'SC-5'],
  glossary: [
    GlossaryTerm('Hebbian Learning', 'Correlation rule dW proportional to x * y strengthening co-firing connections.'),
    GlossaryTerm('ADALINE', 'Adaptive Linear Neuron minimizing MSE on linear pre-activations prior to thresholding.'),
    GlossaryTerm('Delta Rule (LMS)', 'Gradient step w <- w + eta*(target - z)*x on linear output z.'),
    GlossaryTerm('Weight Decay', 'Regularization preventing unbounded weight growth under pure Hebbian updates.'),
  ],
  theory: [
    TheorySection(
      'The Perceptron Learning Rule',
      'Frank Rosenblatt\'s Perceptron computes a weighted sum net = w·x + b and applies a hard bipolar threshold (+1 if net >= 0, else -1). Weights update only when a sample is misclassified (error != 0). On any linearly separable dataset, the Perceptron Convergence Theorem guarantees convergence in a finite number of steps.',
      equation: 'y_hat = sign(w·x + b),   e = y - y_hat\nw <- w + eta * e * x,   b <- b + eta * e',
      equationCaption: 'Misclassified points nudge the hyperplane directly toward the right side.',
    ),
    TheorySection(
      'ADALINE & the Widrow-Hoff Delta Rule (LMS)',
      'ADALINE (Adaptive Linear Neuron) compares the target label y directly against the continuous linear activation z = w·x + b before thresholding. This corresponds to stochastic gradient descent on mean squared error (LMS).',
      equation: 'J(w) = 0.5 * (y - z)^2,   z = w·x + b\nw <- w + eta * (y - z) * x,   b <- b + eta * (y - z)',
      equationCaption: 'Unlike the Perceptron, ADALINE keeps updating even when classification is already right until z approaches y.',
    ),
    TheorySection(
      '2D Linear Decision Boundary',
      'Both models separate two classes with a single straight line where net = 0. Solving for x2 yields a line whose slope is -w1/w2 and intercept is -b/w2.',
      equation: 'w1*x1 + w2*x2 + b = 0   =>   x2 = -(w1*x1 + b) / w2',
      equationCaption: 'Class +1 lies on the positive half-plane; Class -1 lies on the negative half-plane.',
    ),
    TheorySection(
      'Effect of Learning Rate (eta)',
      'Small eta yields smooth, stable boundary updates that may take more epochs to converge. Very large eta can cause ADALINE to overshoot the MSE minimum and oscillate or diverge.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with Perceptron selected, learning rate 0.10, and tap Step Epoch once.',
      'Watch misclassified points highlighted and the decision line shift to reduce error.',
    ),
    ProcedureStep(
      'Tap Train and wait until Perceptron reaches 0 / 8 misclassified.',
      'Check the Epoch Total Error curve dropping sharply to 0 and stopping automatically.',
    ),
    ProcedureStep(
      'Switch to ADALINE (Delta Rule) and tap Train.',
      'Notice ADALINE reaches 0 / 8 misclassified quickly, yet continues refining continuous linear error across epochs.',
    ),
    ProcedureStep(
      'Increase Learning Rate (η) to 0.40 on ADALINE and reset/train again.',
      'Observe larger step oscillations in the epoch error plot compared with η = 0.05.',
    ),
    ProcedureStep(
      'Compare the final weights (w₁, w₂, b) and boundary margin between Perceptron and ADALINE.',
      'ADALINE tends to center the hyperplane more evenly between the two classes.',
    ),
  ],
  preTest: [
    Question(
      'What activation function does the Perceptron apply during training updates?',
      ['Linear identity', 'Hard step/sign threshold', 'Softmax', 'Gaussian RBF'],
      1,
      'Perceptron applies a hard threshold (+1 / -1) before computing the error e = y - y_hat.',
    ),
    Question(
      'What activation does ADALINE compare against the target label in its Delta Rule?',
      ['Binary {0, 1}', 'Continuous linear net input z = w·x + b', 'Hard sign output', 'Sigmoid squared'],
      1,
      'ADALINE uses the linear pre-activation z prior to thresholding.',
    ),
    Question(
      'In 2D, what does the equation w1*x1 + w2*x2 + b = 0 represent?',
      ['A circle', 'The linear decision boundary separating +1 and -1', 'The learning rate schedule', 'The training error'],
      1,
      'Points with net > 0 are classified +1; points with net < 0 are classified -1.',
    ),
    Question(
      'When does a Perceptron skip updating weights for a training sample?',
      ['Always', 'Whenever the sample is correctly classified (error = 0)', 'Whenever learning rate > 0', 'At epoch 1'],
      1,
      'When y_hat == y, error is 0 and no weight change occurs.',
    ),
    Question(
      'Which optimization objective does the Widrow-Hoff Delta Rule (LMS) minimize?',
      ['Mean Squared Error (MSE)', 'Classification accuracy', 'Entropy', 'Number of layers'],
      0,
      'LMS performs gradient descent on 0.5 * (y - z)^2.',
    ),
  ],
  postTest: [
    Question(
      'If x = [1, 2], w = [0.5, 0.5], and b = 0, what is the net input z?',
      ['0.5', '1.0', '1.5', '2.0'],
      2,
      'z = 0.5(1) + 0.5(2) + 0 = 1.5.',
    ),
    Question(
      'For the same sample with target y = -1 and Perceptron output y_hat = +1, what is the error e = y - y_hat?',
      ['0', '-1', '-2', '+2'],
      2,
      'e = -1 - (+1) = -2.',
    ),
    Question(
      'Why can ADALINE continue updating weights even after achieving 0 / 8 misclassified points?',
      ['It ignores labels', 'Its continuous linear error (y - z) can still be non-zero', 'It cannot classify linearly separable data', 'It resets weights each epoch'],
      1,
      'Even when sign(z) == y, z may differ from +1 or -1.',
    ),
    Question(
      'What does the Perceptron Convergence Theorem guarantee?',
      ['Perceptron solves XOR', 'Perceptron converges in finite steps on linearly separable data', 'Perceptron always needs 100 epochs', 'Weights always stay positive'],
      1,
      'For any linearly separable dataset, Perceptron finds a separating hyperplane in finite updates.',
    ),
    Question(
      'What happens to ADALINE training if the learning rate eta is set excessively high?',
      ['It converges instantly to zero MSE', 'It can overshoot and oscillate or diverge', 'It freezes all weights', 'It turns into a Step function'],
      1,
      'Oversized gradient steps bounce past the minimum of the quadratic MSE bowl.',
    ),
    Question(
      'Solving w1*x1 + w2*x2 + b = 0 for x2 gives which slope?',
      ['w1 / w2', '-w1 / w2', '-b / w2', 'w2 / w1'],
      1,
      'x2 = -(w1/w2)*x1 - b/w2, so the slope is -w1/w2.',
    ),
    Question(
      'In the Delta Rule w <- w + eta*(y - z)*x, what is the bias update?',
      ['b <- b + eta * (y - z)', 'b <- b + eta * x1', 'b <- b * eta', 'b never changes'],
      0,
      'Bias corresponds to a constant input x0 = 1, so db = eta * (y - z).',
    ),
    Question(
      'Why is pure Hebbian learning (dW = eta * x * y) prone to unbounded weight growth?',
      ['Weights are divided by 2 each step', 'It lacks error feedback or normalization/decay', 'Learning rate is negative', 'Outputs are always 0'],
      1,
      'Without an error signal or decay, repeated co-activation grows weights without bound.',
    ),
    Question(
      'What shape is the ADALINE MSE loss surface as a function of weights?',
      ['A convex quadratic bowl with a single global minimum', 'A fractal surface', 'A discrete staircase', 'Flat everywhere'],
      0,
      'Squared error of a linear neuron is strictly convex (a single global basin).',
    ),
    Question(
      'Which single-layer limitation do both Perceptron and ADALINE share?',
      ['Neither can learn AND', 'Neither can solve non-linearly separable tasks like XOR', 'Neither uses a bias term', 'Neither accepts real-valued inputs'],
      1,
      'Both models produce a single linear hyperplane in input space.',
    ),
  ],
  references: [
    Reference(
      'Adaptive Switching Circuits',
      'B. Widrow & M. E. Hoff (1960) — IRE WESCON Convention Record',
    ),
    Reference(
      'The Perceptron: A Probabilistic Model for Information Storage and Organization in the Brain',
      'Frank Rosenblatt (1958) — Psychological Review, 65(6), 386-408',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: SC-3 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
  simulationBuilder: _buildSimulation,
);
