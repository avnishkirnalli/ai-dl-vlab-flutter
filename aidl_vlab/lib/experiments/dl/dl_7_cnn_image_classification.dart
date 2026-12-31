import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_5_sim.dart';

/// DL-7 — Independent experiment unit.
/// Live digit and shape classification with bundled on-device TFLite models.
const Experiment dl7Experiment = Experiment(
  id: 37,
  code: 'DL-5',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-7-cnn-image-classification',
  title: 'CNN Image Classification',
  tagline: 'Draw digits and shapes for live TFLite conv maps',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 25,
  icon: Icons.draw_rounded,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Draw digits or shapes on a touch canvas and classify them live with 4 TFLite CNNs (C1, C2, C3, Shape-C2) while inspecting intermediate conv maps.',
  outcomes: [
    'Downsample 280x280 touch drawings to 28x28 normalized [0,1] grayscale tensors',
    'Compare shallow C1 vs deeper C2/C3 CNN feature-map hierarchies',
    'Evaluate shape vs digit class probability distributions',
  ],
  prerequisites: ['DL-4'],
  unlocks: ['DL-6', 'AI-6', 'AI-7', 'AI-8'],
  glossary: [
    GlossaryTerm(
      '2D Convolution',
      'Sliding learnable kernel computing local weighted sums across an image.',
    ),
    GlossaryTerm(
      'Max Pooling',
      'Downsampling operator keeping the strongest activation in each spatial window.',
    ),
    GlossaryTerm(
      'Channel Depth',
      'Number of distinct filter feature maps extracted at a convolutional layer.',
    ),
    GlossaryTerm(
      'Logits / Softmax',
      'Unnormalized class scores mapped to a probability simplex summing to 1.',
    ),
  ],
  theory: [
    TheorySection(
      'Convolutional layers',
      'A convolutional layer applies learned kernels to local neighborhoods. Each kernel produces a feature channel that responds to patterns such as edges or curves.',
      equation: 'Y(i,j,k) = φ(ΣₐΣᵦΣc X(i+a,j+b,c) W(a,b,c,k) + bₖ)',
      equationCaption: 'Convolution, bias, and activation',
      diagramId: 'dl5-fig1',
    ),
    TheorySection(
      'Pooling and feature hierarchy',
      'Pooling reduces spatial resolution while preserving strong responses. Deeper CNNs can combine simple patterns into more task-specific representations.',
      equation: 'P(i,j,k) = max₍ₐ,ᵦ₎ X(2i+a, 2j+b, k)',
      equationCaption: '2 × 2 max pooling',
    ),
    TheorySection(
      'Classification scores',
      'The final layer returns one score for each class. Softmax converts logits to a normalized distribution when the model exports logits.',
      equation: 'pₖ = exp(zₖ) / Σⱼ exp(zⱼ)',
      equationCaption: 'Softmax class probability',
    ),
    TheorySection(
      'Input normalization',
      'The drawing canvas is a black 280 × 280 image with white strokes. It is resized to 28 × 28, converted to grayscale, and scaled to [0,1] before inference.',
      equation: 'xgray = (R + G + B) / (3 × 255)',
      equationCaption: 'Per-pixel grayscale normalization',
    ),
  ],
  preTest: [
    Question(
      'What is the main purpose of a convolutional layer?',
      [
        'Learn local visual features',
        'Sort class labels alphabetically',
        'Increase the input image size',
        'Normalize the loss to zero',
      ],
      0,
      'Convolutions apply learned filters to local image regions to extract features.',
    ),
    Question(
      'What does max pooling commonly do?',
      [
        'Downsample spatial dimensions using local maxima',
        'Add new image color channels',
        'Choose the final class label',
        'Increase kernel width at every pixel',
      ],
      0,
      'Max pooling reduces spatial resolution while retaining the largest local activation.',
    ),
    Question(
      'How many labels does a digit model classify?',
      ['10', '3', '28', '1000'],
      0,
      'The digit classifiers have one class for each digit from 0 through 9.',
    ),
    Question(
      'What does a feature-map channel represent?',
      [
        'A learned filter response across spatial locations',
        'A separate training dataset',
        'The number of image rows',
        'The final class probability only',
      ],
      0,
      'Each channel contains activations produced by a learned filter.',
    ),
    Question(
      'Why normalize drawing pixels to [0,1]?',
      [
        'Match the input scale expected by the bundled CNNs',
        'Convert the drawing to a class label',
        'Increase the number of pixels',
        'Disable all convolution operations',
      ],
      0,
      'The models are trained to receive grayscale values scaled to the unit interval.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select a model.',
      'Choose one of the digit CNNs or the three-class shape CNN.',
    ),
    ProcedureStep(
      'Draw a digit or shape on the black canvas.',
      'Use touch, a mouse, or a stylus to create a white stroke.',
    ),
    ProcedureStep(
      'Classify the drawing.',
      'The app resizes and normalizes the canvas, then runs the matching bundled TFLite model.',
    ),
    ProcedureStep(
      'Read the class scores.',
      'Compare the predicted class with the scores for the remaining labels.',
    ),
    ProcedureStep(
      'Inspect intermediate feature maps and compare models.',
      'Select a feature-map resolution and repeat the same drawing with a different CNN architecture.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What is the model input resolution?',
      ['28 × 28', '280 × 280', '224 × 224', '10 × 10'],
      0,
      'The 280 × 280 drawing is resized to 28 × 28 before inference.',
    ),
    Question(
      'What is the normalized range for the grayscale input?',
      ['0 to 1', '0 to 255', '-1 to 1', '0 to 100'],
      0,
      'Grayscale pixel intensities are divided by 255.',
    ),
    Question(
      'What does CNN-C1 represent in this lab?',
      [
        'A digit CNN with one convolutional feature stage',
        'The shape model with one output',
        'A 1 × 1 input image',
        'A non-neural nearest-neighbor method',
      ],
      0,
      'CNN-C1 is the shallow digit model with a single convolutional feature stage.',
    ),
    Question(
      'How many categories are in the shape model?',
      ['3', '10', '28', '1000'],
      0,
      'The shape model predicts Circle, Square, or Triangle.',
    ),
    Question(
      'What does the heatmap show?',
      [
        'Channel-averaged spatial activations',
        'The original RGB drawing',
        'Only the final predicted label',
        'Training accuracy over epochs',
      ],
      0,
      'Each displayed cell is the mean activation across channels at that spatial position.',
    ),
    Question(
      'How do CNN-C1, CNN-C2, and CNN-C3 differ?',
      [
        'By depth and feature extraction stages',
        'Only by the drawing color',
        'Only by class names',
        'By using different screen sizes',
      ],
      0,
      'The digit models provide progressively deeper feature extraction architectures.',
    ),
    Question(
      'What is a class score used for?',
      [
        'Ranking a model’s possible output classes',
        'Changing the pixel resolution',
        'Selecting a convolution kernel manually',
        'Erasing the canvas',
      ],
      0,
      'The class scores are sorted to identify the strongest model prediction.',
    ),
    Question(
      'Why does the simulation resize the drawing?',
      [
        'The bundled CNNs expect a 28 × 28 input tensor',
        'It makes every drawing a perfect circle',
        'It changes digit labels to shapes',
        'It removes the model output',
      ],
      0,
      'Resizing ensures the drawing matches the input tensor dimensions.',
    ),
    Question(
      'Which model should be selected to classify a triangle?',
      ['Shape CNN-C2', 'CNN-C1', 'CNN-C2', 'CNN-C3'],
      0,
      'The shape model is trained for Circle, Square, and Triangle classes.',
    ),
    Question(
      'What does a feature-map channel count describe?',
      [
        'How many learned feature responses are present',
        'The number of input rows',
        'The number of models in the app',
        'The predicted score as a percentage',
      ],
      0,
      'Channel depth is the count of distinct feature maps at that layer.',
    ),
  ],
  references: [
    Reference(
      'Gradient-Based Learning Applied to Document Recognition',
      'LeCun et al., Proceedings of the IEEE, 1998.',
    ),
    Reference(
      'Deep Learning',
      'Goodfellow, Bengio, and Courville, MIT Press, 2016.',
    ),
    Reference(
      'TensorFlow Lite for Flutter',
      'tflite_flutter package documentation and API.',
    ),
  ],
);

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Dl5Simulation();
