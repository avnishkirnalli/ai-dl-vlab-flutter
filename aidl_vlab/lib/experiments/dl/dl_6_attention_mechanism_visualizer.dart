import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_4_sim.dart';

/// DL-6 — Independent experiment unit.
/// Live MobileNetV2 feature-map visualization with on-device TFLite inference.
const Experiment dl6Experiment = Experiment(
  id: 36,
  code: 'DL-4',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-6-attention-mechanism-visualizer',
  title: 'CNN Feature Map Visualization',
  tagline: 'Inspect MobileNetV2 feature maps and Top-5 classes',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 25,
  icon: Icons.image_search_rounded,
  gradient: [Color(0xFFAD1457), Color(0xFF6B0000)],
  aim: 'Run MobileNetV2 FP16 TFLite inference on bundled photos to inspect Top-5 ImageNet predictions and 5 intermediate convolutional feature-map heatmaps.',
  outcomes: [
    'Preprocess images via square center-crop and [0,255] RGB resizing for MobileNetV2',
    'Interpret spatial vs channel hierarchy from 112x112 early edges to 7x7x320 semantics',
    'Read Top-5 Softmax class probabilities from ImageNet logits',
  ],
  prerequisites: ['SC-4', 'DL-1', 'DL-2', 'MA-1'],
  unlocks: ['DL-5', 'DL-7'],
  glossary: [
    GlossaryTerm(
      'MobileNetV2',
      'Lightweight mobile CNN using depthwise separable convolutions and inverted residuals.',
    ),
    GlossaryTerm(
      'Feature Map',
      '2D spatial activation grid produced by a convolutional filter bank.',
    ),
    GlossaryTerm(
      'Depthwise Separable Conv',
      'Factorized convolution splitting spatial filtering from 1x1 channel mixing.',
    ),
    GlossaryTerm(
      'Receptive Field',
      'Input image region influencing a single deeper feature-map activation.',
    ),
  ],
  theory: [
    TheorySection(
      'Convolutional feature maps',
      'A convolution applies learned filters across local image neighborhoods. Each output channel records the response of one learned filter at every spatial position.',
      equation: 'Y(i,j,k) = φ(ΣₐΣᵦΣc X(i+a,j+b,c) W(a,b,c,k) + bₖ)',
      equationCaption: 'Convolution, bias, and activation',
      diagramId: 'dl4-fig1',
    ),
    TheorySection(
      'MobileNetV2 efficiency',
      'MobileNetV2 uses depthwise spatial filtering followed by pointwise channel mixing. Inverted residual blocks expand channels, apply depthwise convolution, then project back to a compact representation.',
      equation: 'Cₘᵤₗₜᵢ ≈ K²Cᵢₙ + CᵢₙCₒᵤₜ',
      equationCaption: 'Depthwise-separable convolution multiply count',
    ),
    TheorySection(
      'Spatial feature summaries',
      'A feature tensor has shape [N,H,W,C]. Averaging its channels at each location gives a 2D activation map; averaging all activations gives a global mean.',
      equation: 'A(i,j) = (1/C) Σₖ F(i,j,k)',
      equationCaption: 'Channel-averaged spatial activation',
    ),
    TheorySection(
      'Image classification',
      'The classification head produces one score per ImageNet class. Sorting scores in descending order yields the Top-5 predictions; these scores are model outputs and need not be calibrated probabilities.',
      equation: 'Top5 = argsortₖ(sₖ)↓[0:5]',
      equationCaption: 'Highest-scoring class indices',
    ),
  ],
  preTest: [
    Question(
      'What does a feature map represent?',
      [
        'Responses of filters across spatial locations',
        'A list of training labels',
        'The original image bytes',
        'Only the model weights',
      ],
      0,
      'A feature map stores activation values produced by a learned filter bank.',
    ),
    Question(
      'What is the shape convention used for a CNN feature tensor?',
      ['[N,H,W,C]', '[C,N,H,W] only', '[H+W,C]', '[N,C]'],
      0,
      'The simulation reads feature maps in batch, height, width, channel order.',
    ),
    Question(
      'Why does MobileNetV2 use depthwise-separable convolutions?',
      [
        'To reduce computation and parameters',
        'To remove all nonlinearities',
        'To avoid image inputs',
        'To guarantee perfect accuracy',
      ],
      0,
      'Separating spatial and channel mixing is much cheaper than a full convolution.',
    ),
    Question(
      'How is the displayed spatial activation computed?',
      [
        'Average across channels at each location',
        'Take the largest label index',
        'Average all pixels in the input image',
        'Sum the model weights',
      ],
      0,
      'Each spatial cell averages the activations of all channels at that location.',
    ),
    Question(
      'What does a Top-5 list show?',
      [
        'Five classes with the largest output scores',
        'Five highest-resolution feature maps',
        'Five image pixels',
        'Five model layers with most weights',
      ],
      0,
      'The five largest class scores are ranked and displayed.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose a bundled sample image.',
      'The preview updates to the selected image.',
    ),
    ProcedureStep(
      'Review the model input preparation.',
      'The image is center-cropped, resized to 224 × 224, and represented as RGB float values from 0 to 255.',
    ),
    ProcedureStep(
      'Run MobileNetV2 inference.',
      'The on-device FP16 TFLite model returns class scores and intermediate tensors.',
    ),
    ProcedureStep(
      'Compare the Top-5 predictions.',
      'Read the labels and relative model scores in descending order.',
    ),
    ProcedureStep(
      'Select different feature-map resolutions.',
      'Inspect the channel-averaged heatmap and compare spatial size, channels, mean, and maximum.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'Which input dimensions are used by this MobileNetV2 lab?',
      [
        '224 × 224 RGB',
        '28 × 28 grayscale',
        '512 × 512 RGBA',
        '64 × 64 one-channel',
      ],
      0,
      'The bundled model receives 224 × 224 RGB images.',
    ),
    Question(
      'What is the input pixel range after preprocessing?',
      ['0–255', '0–1 only', '-1–1', '0–1000'],
      0,
      'Preprocessing preserves RGB values in the 0–255 range.',
    ),
    Question(
      'In [N,H,W,C], what does C mean?',
      [
        'Number of feature channels',
        'Number of classes',
        'Image crop width',
        'Number of batches per epoch',
      ],
      0,
      'C is the number of learned channels in the tensor.',
    ),
    Question(
      'How are channel activations reduced for the displayed heatmap?',
      [
        'Their mean at each spatial coordinate',
        'Their maximum across all model layers',
        'Their class-label index',
        'Their image-wide standard deviation',
      ],
      0,
      'The map averages channel values independently at each pixel location.',
    ),
    Question(
      'What does a larger number of channels often indicate in deeper CNN layers?',
      [
        'More feature dimensions are represented',
        'The input image became larger',
        'The batch size must be zero',
        'The network stopped computing',
      ],
      0,
      'Deeper representations commonly use more channels while spatial dimensions shrink.',
    ),
    Question(
      'What is the purpose of the center crop?',
      [
        'Make a square image before resizing',
        'Remove all color channels',
        'Convert labels into pixels',
        'Change the model weights',
      ],
      0,
      'A centered square crop avoids stretching the input image to a different aspect ratio.',
    ),
    Question(
      'How are the Top-5 classes selected?',
      [
        'Sort the 1000 class scores from highest to lowest',
        'Choose five labels alphabetically',
        'Select the first five output tensors',
        'Sort by label length',
      ],
      0,
      'The simulation ranks the scores and displays the five largest.',
    ),
    Question(
      'Does a high activation heatmap prove a class prediction is correct?',
      [
        'No; it visualizes activation strength, not a complete explanation',
        'Yes, always',
        'Only when the map is 7 × 7',
        'Only for grayscale images',
      ],
      0,
      'A channel-averaged activation map is not a direct explanation or correctness guarantee.',
    ),
    Question(
      'Why can two feature maps have different spatial resolutions?',
      [
        'Strides and downsampling change spatial dimensions through the network',
        'Labels determine tensor width',
        'The sample dropdown changes model architecture',
        'Channels are converted to RGB',
      ],
      0,
      'Downsampling operations reduce the feature maps’ spatial dimensions.',
    ),
    Question(
      'What does the FP16 label describe?',
      [
        'The model’s reduced-precision floating-point representation',
        'The image has 16 pixels',
        'The model has 16 classes',
        'The top score is 16%',
      ],
      0,
      'FP16 identifies a half-precision floating-point model representation.',
    ),
  ],
  references: [
    Reference(
      'MobileNetV2: Inverted Residuals and Linear Bottlenecks',
      'Sandler et al., CVPR 2018.',
    ),
    Reference(
      'ImageNet Large Scale Visual Recognition Challenge',
      'Russakovsky et al., International Journal of Computer Vision, 2015.',
    ),
    Reference(
      'TensorFlow Lite for Flutter',
      'tflite_flutter package documentation and API.',
    ),
  ],
);

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Dl4Simulation();
