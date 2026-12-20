import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_1_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment experiment) =>
    const Dl1Simulation();

const Experiment dl1Experiment = Experiment(
  id: 33,
  code: 'DL-1',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-1-optimizers-and-learning-rate-comparison',
  title: 'Optimizers and Learning Rate Comparison',
  tagline: 'Compare SGD, Momentum, RMSProp, and Adam',
  level: 'Intermediate',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.speed_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Animate SGD, Momentum, RMSProp, and Adam on a non-convex 2D surface and compare their ranked final losses.',
  outcomes: [
    'Compare step trajectories of SGD, Momentum, RMSProp, and Adam',
    'Tune learning rate and training steps to balance speed vs oscillation',
    'Explain adaptive per-parameter step scaling in RMSProp and Adam',
  ],
  prerequisites: ['MA-5', 'ST-7', 'SC-4'],
  unlocks: ['DL-3', 'DL-4', 'DL-7', 'AI-8'],
  theory: [
    TheorySection(
      'Loss landscapes and gradients',
      'Training seeks parameter values that reduce a scalar loss. The gradient gives the local direction of steepest increase, so optimizers move against it. This surface includes a smooth bowl and a small periodic ripple.',
      equation: 'L(x,y) = 0.5(x−2)² + 0.3(y+1)² + 0.12 sin(2x) cos(2y)',
      equationCaption: 'The objective used in this experiment',
    ),
    TheorySection(
      'Stochastic Gradient Descent',
      'SGD applies the current gradient directly. A large learning rate can overshoot, while a very small one can make progress slow.',
      equation: 'θₜ₊₁ = θₜ − η∇L(θₜ)',
      equationCaption: 'η is the learning rate',
    ),
    TheorySection(
      'Momentum and RMSProp',
      'Momentum accumulates a smoothed velocity. RMSProp instead scales each coordinate using a moving average of squared gradients.',
      equation: 'vₜ = 0.9vₜ₋₁ + gₜ;   sₜ = 0.9sₜ₋₁ + 0.1gₜ²',
      equationCaption: 'Momentum velocity and RMSProp square average',
    ),
    TheorySection(
      'Adam and bias correction',
      'Adam combines first- and second-moment estimates. Bias correction compensates for their initial values being zero, especially in the first few steps.',
      equation: 'm̂ₜ=mₜ/(1−β₁ᵗ), v̂ₜ=vₜ/(1−β₂ᵗ); θₜ₊₁=θₜ−ηm̂ₜ/(√v̂ₜ+ε)',
      equationCaption: 'Adam update with β₁=0.9, β₂=0.999',
    ),
  ],
  glossary: [
    GlossaryTerm(
      'SGD',
      'Stochastic Gradient Descent updating weights along the raw negative gradient.',
    ),
    GlossaryTerm(
      'RMSProp',
      'Divides gradient steps by an exponential moving average of squared gradients.',
    ),
    GlossaryTerm(
      'Momentum',
      'Exponentially smoothed gradient velocity that accelerates through ravines.',
    ),
    GlossaryTerm(
      'Non-Convex Surface',
      'Loss landscape with ripples or local basins where optimizer choice strongly affects final loss.',
    ),
  ],
  preTest: [
    Question(
      'Which quantity points in the direction of steepest increase of a differentiable loss?',
      [
        'The gradient',
        'The Hessian determinant',
        'The parameter average',
        'The loss minimum',
      ],
      0,
      'The gradient points toward steepest local increase; descent moves in the opposite direction.',
    ),
    Question(
      'What does the learning rate control?',
      [
        'The number of model parameters',
        'The size of each parameter update',
        'The loss function shape',
        'The number of classes',
      ],
      1,
      'The learning rate scales the optimizer’s update at each step.',
    ),
    Question(
      'What extra state does classical momentum maintain?',
      [
        'A velocity from previous gradients',
        'A sorted data set',
        'A confusion matrix',
        'A random forest',
      ],
      0,
      'Momentum accumulates a velocity that combines current and past gradients.',
    ),
    Question(
      'Which optimizer scales updates using a moving average of squared gradients?',
      ['SGD', 'Momentum', 'RMSProp', 'Batch normalization'],
      2,
      'RMSProp adapts coordinate-wise step sizes using an exponential average of squared gradients.',
    ),
    Question(
      'What is the main idea behind Adam?',
      [
        'Combine momentum and adaptive scaling',
        'Remove the loss function',
        'Use no gradients',
        'Fix every parameter at zero',
      ],
      0,
      'Adam combines moving averages of gradients and squared gradients.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose an optimizer',
      'Start with Adam, then select SGD, Momentum, and RMSProp to compare update paths.',
    ),
    ProcedureStep(
      'Set the learning rate',
      'Use the same learning rate for fair comparisons, then vary it to observe overshooting or slow progress.',
    ),
    ProcedureStep(
      'Set training steps',
      'Choose the number of updates and inspect the initial point in parameter space.',
    ),
    ProcedureStep(
      'Run or step the simulation',
      'Advance the optimizer and observe its parameter trajectory and current loss.',
    ),
    ProcedureStep(
      'Compare final losses',
      'After training, compare all four methods and explain how their update rules shaped the result.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'In gradient descent, which update direction tends to reduce the loss locally?',
      [
        'The negative gradient',
        'The positive gradient',
        'The largest parameter',
        'The previous loss value',
      ],
      0,
      'For a sufficiently small step, moving opposite the gradient reduces the loss locally.',
    ),
    Question(
      'What is the role of η in θₜ₊₁ = θₜ − ηgₜ?',
      [
        'Momentum decay',
        'Learning rate',
        'Gradient dimension',
        'Bias correction',
      ],
      1,
      'η controls how large a step is taken along the update direction.',
    ),
    Question(
      'Why can an excessively large learning rate be harmful?',
      [
        'It may overshoot low-loss regions',
        'It forces the gradient to zero',
        'It removes all parameters',
        'It prevents computation of loss',
      ],
      0,
      'Large steps can jump across a minimum or cause unstable oscillations.',
    ),
    Question(
      'Momentum updates its velocity using which information?',
      [
        'Current gradient and previous velocity',
        'Only final loss',
        'Only parameter labels',
        'Squared prediction error alone',
      ],
      0,
      'The velocity is an exponential accumulation of past and current gradients.',
    ),
    Question(
      'RMSProp uses its moving square average to:',
      [
        'Scale each coordinate’s update',
        'Choose training labels',
        'Increase the number of epochs',
        'Compute a confusion matrix',
      ],
      0,
      'Dividing by the root of the square average adapts each coordinate’s effective step size.',
    ),
    Question(
      'Adam’s first-moment estimate is an average of:',
      ['Gradients', 'Squared parameters', 'Class labels', 'Loss values only'],
      0,
      'The first moment tracks an exponentially weighted average of gradients.',
    ),
    Question(
      'Why does Adam use bias correction?',
      [
        'Moment estimates start at zero',
        'The loss is always negative',
        'The parameter range is infinite',
        'The gradients are sorted',
      ],
      0,
      'Zero-initialized moment estimates are biased toward zero early in training.',
    ),
    Question(
      'What does each point in the plotted trajectory represent?',
      [
        'A pair of parameter values during training',
        'A training class label',
        'A separate model layer',
        'A batch of images',
      ],
      0,
      'The path records the two parameter coordinates after each optimizer update.',
    ),
    Question(
      'Why compare methods at the same learning rate and step count?',
      [
        'To make the comparison more controlled',
        'To guarantee identical paths',
        'To remove the loss surface',
        'To make gradients unnecessary',
      ],
      0,
      'Holding settings fixed helps isolate the effect of optimizer choice.',
    ),
    Question(
      'What does a lower final loss indicate in this simulation?',
      [
        'The parameters have reached a lower-loss point',
        'The model used more labels',
        'The learning rate was zero',
        'The path contained fewer coordinates',
      ],
      0,
      'Final loss measures the objective at the ending parameter values; lower is better for this objective.',
    ),
  ],
  references: [
    Reference(
      'An overview of gradient descent optimization algorithms',
      'Ruder, S. (2016). arXiv:1609.04747.',
    ),
    Reference(
      'Adam: A Method for Stochastic Optimization',
      'Kingma, D. P. and Ba, J. (2015). ICLR.',
    ),
    Reference(
      'Deep Learning',
      'Goodfellow, I., Bengio, Y., and Courville, A. (2016). MIT Press, Chapter 8.',
    ),
  ],
);
