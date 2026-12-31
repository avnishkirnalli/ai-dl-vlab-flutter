import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_3_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment experiment) =>
    const Dl3Simulation();

const Experiment dl5Experiment = Experiment(
  id: 35,
  code: 'DL-5',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-5-cnn-feature-map-visualization',
  title: 'CNN Feature Map Visualization',
  tagline: 'Explore the website autoencoder reconstruction simulation',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 25,
  icon: Icons.filter_center_focus_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Run 9 real MNIST TFLite autoencoders across bottleneck sizes (2, 8, 32) and variants (Linear, ReLU, DAE) to inspect latent codes and anomaly thresholds.',
  outcomes: [
    'Relate bottleneck dimension to reconstruction fidelity vs compression',
    'Compare Linear, ReLU, and Denoising (DAE) autoencoder reconstructions',
    'Detect out-of-distribution Fashion-MNIST anomalies via MSE thresholds',
  ],
  prerequisites: ['ML-3', 'ML-5', 'DL-2', 'DL-4'],
  unlocks: ['DL-7', 'DL-8', 'AI-6', 'AI-7', 'AI-8'],
  theory: [
    TheorySection(
      'Encoder and decoder',
      'An autoencoder learns an encoder that maps an input into a compact latent code and a decoder that reconstructs the input from that code.',
      equation: 'z = fₑ(x),   x̂ = f_d(z)',
      equationCaption: 'Encoding and reconstruction',
    ),
    TheorySection(
      'Bottleneck and reconstruction',
      'A smaller latent space forces stronger compression and may lose detail. Larger bottlenecks can retain more information but use a wider representation.',
      equation: 'z ∈ ℝᵏ,   k ∈ {2, 8, 32}',
      equationCaption: 'The available latent dimensions',
    ),
    TheorySection(
      'Reconstruction error',
      'The model reports the mean squared pixel error between the input and reconstruction. The lab compares this value with a model-specific threshold.',
      equation: 'MSE(x,x̂) = (1/784) Σᵢ (xᵢ − x̂ᵢ)²',
      equationCaption: 'Per-pixel reconstruction error',
    ),
    TheorySection(
      'Denoising and anomaly detection',
      'A denoising autoencoder learns to reconstruct clean inputs from corrupted examples. Inputs unlike the training distribution can reconstruct poorly and exceed a chosen anomaly threshold.',
      equation: 'anomaly ⇔ MSE(x,x̂) > τ',
      equationCaption: 'τ is calibrated for each provided model',
    ),
  ],
  glossary: [
    GlossaryTerm(
      'Encoder / Decoder',
      'Sub-networks compressing input x into latent code z and reconstructing x_hat from z.',
    ),
    GlossaryTerm(
      'Bottleneck',
      'Low-dimensional latent layer forcing compact representation learning.',
    ),
    GlossaryTerm(
      'Denoising Autoencoder',
      'Model trained to recover clean targets from corrupted inputs.',
    ),
    GlossaryTerm(
      'Reconstruction Error',
      'Mean squared pixel difference between input and output used for anomaly scoring.',
    ),
  ],
  preTest: [
    Question(
      'What is the latent representation?',
      [
        'A compressed code produced by the encoder',
        'The original image label',
        'A validation threshold',
        'The decoder’s pixel grid',
      ],
      0,
      'The encoder maps the input into a compact latent code.',
    ),
    Question(
      'What is the role of the decoder?',
      [
        'Reconstruct the input from the latent code',
        'Select a sample label',
        'Choose the model threshold',
        'Flatten the output errors',
      ],
      0,
      'The decoder maps the latent representation back to a reconstruction.',
    ),
    Question(
      'How many values are in a flattened 28 × 28 image?',
      ['784', '28', '56', '1,568'],
      0,
      'A 28-by-28 image contains 784 pixel values.',
    ),
    Question(
      'What does a narrower bottleneck generally require?',
      [
        'More compression into fewer latent values',
        'More input pixels',
        'A higher anomaly threshold in every model',
        'No decoder',
      ],
      0,
      'A smaller latent dimension forces the model to encode information more compactly.',
    ),
    Question(
      'What does reconstruction error measure?',
      [
        'Difference between input pixels and reconstructed pixels',
        'Number of latent dimensions',
        'Image file size',
        'Model inference time',
      ],
      0,
      'The reported MSE summarizes the per-pixel difference between input and output.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose a demo input',
      'Select a digit sample or an unusual Fashion-MNIST example from the bundled data.',
    ),
    ProcedureStep(
      'Choose an autoencoder',
      'Select a latent size and Linear, ReLU, or Denoising model variant.',
    ),
    ProcedureStep(
      'Run on-device inference',
      'Run the selected bundled TFLite model and wait for reconstruction, latent, and error outputs.',
    ),
    ProcedureStep(
      'Inspect the reconstruction',
      'Compare the original and reconstructed 28 × 28 images and inspect the latent values.',
    ),
    ProcedureStep(
      'Evaluate the error threshold',
      'Compare the model-reported reconstruction error with its model-specific anomaly threshold.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What does an encoder produce?',
      [
        'A latent representation',
        'A top-5 class list',
        'A confusion matrix',
        'A regularization coefficient',
      ],
      0,
      'The encoder transforms the input into a compressed code.',
    ),
    Question(
      'What does an autoencoder attempt to reconstruct?',
      [
        'Its input',
        'A random label',
        'The anomaly threshold',
        'The model file',
      ],
      0,
      'An autoencoder is trained to reproduce its input at the output.',
    ),
    Question(
      'How many input values does the supplied 28 × 28 image contain?',
      ['784', '28', '2', '32'],
      0,
      'Flattening 28 rows of 28 pixels produces 784 values.',
    ),
    Question(
      'What is the likely trade-off of a smaller latent dimension?',
      [
        'Stronger compression, potentially less reconstruction detail',
        'More output labels',
        'No inference cost',
        'A guaranteed lower error',
      ],
      0,
      'Narrow bottlenecks compress more and may discard information needed for detailed reconstructions.',
    ),
    Question(
      'What does the ReLU variant change?',
      [
        'The autoencoder activation choice',
        'The sample image dimensions',
        'The number of ImageNet classes',
        'The test screen size',
      ],
      0,
      'The selected model variant uses its named activation type.',
    ),
    Question(
      'What is a denoising autoencoder trained to do?',
      [
        'Recover a clean input from a corrupted version',
        'Classify every pixel',
        'Increase the latent vector size at runtime',
        'Replace the decoder with a threshold',
      ],
      0,
      'Denoising autoencoders learn to reconstruct clean targets from noisy inputs.',
    ),
    Question(
      'How is the displayed anomaly decision made?',
      [
        'Compare model reconstruction error with its threshold',
        'Compare the sample label with zero',
        'Count the latent values',
        'Compare the input image width with 28',
      ],
      0,
      'The app marks an anomaly when the model-reported error exceeds its calibrated threshold.',
    ),
    Question(
      'Are all models expected to use the same anomaly threshold?',
      [
        'No, each model choice has its own threshold',
        'Yes, the threshold is always zero',
        'Yes, it equals the latent size',
        'No threshold is used',
      ],
      0,
      'The supplied threshold values differ by latent size and model variant.',
    ),
    Question(
      'What does the latent value list represent?',
      [
        'Coordinates in the compressed code',
        'The reconstructed pixels',
        'The per-class probabilities',
        'The dataset split',
      ],
      0,
      'Each displayed z value is one coordinate of the latent representation.',
    ),
    Question(
      'What is the source of the inference values in the Flutter app?',
      [
        'The selected on-device TFLite model',
        'A hard-coded reconstruction preview',
        'A browser-only JavaScript model',
        'A random number generator',
      ],
      0,
      'The app runs the bundled TFLite model through its on-device inference service.',
    ),
  ],
  references: [
    Reference(
      'Reducing the Dimensionality of Data with Neural Networks',
      'Hinton, G. E. and Salakhutdinov, R. R. (2006). Science.',
    ),
    Reference(
      'Auto-Encoding Variational Bayes',
      'Kingma, D. P. and Welling, M. (2014). ICLR.',
    ),
    Reference(
      'Anomaly Detection Using Deep Learning Based Image Completion',
      'Haselmann, P., Gruber, D. P., and Tabatabai, P. (2018).',
    ),
  ],
);
