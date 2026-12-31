import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_6_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment experiment) =>
    const Dl6Simulation();

const Experiment dl8Experiment = Experiment(
  id: 38,
  code: 'DL-6',
  stage: StageId.dl,
  simStatus: SimStatus.precomputed,
  slug: 'dl-8-inception-resnet-feature-visualization',
  title: 'Inception-ResNet Feature Visualization',
  tagline: 'Browse precomputed multi-depth Inception-ResNet maps',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 20,
  icon: Icons.call_split_rounded,
  gradient: [Color(0xFFAD1457), Color(0xFF6B0000)],
  aim: 'Inspect precomputed Inception-ResNet-v2 feature-map montages across Early, Middle, and Late layers alongside Top-5 ImageNet predictions.',
  outcomes: [
    'Distinguish precomputed demonstration visualizations from live on-device TFLite inference',
    'Compare multi-branch Inception filters and residual skip connections across depths',
    'Track spatial contraction vs channel expansion (192 -> 1088 -> 2080 channels)',
  ],
  prerequisites: ['DL-5'],
  unlocks: ['AI-8'],
  theory: [
    TheorySection(
      'Inception-ResNet architecture',
      'Inception modules apply parallel convolutions at different receptive-field scales and concatenate their results. Residual connections add a shortcut around the transformed features to support deeper networks.',
      equation: 'y = F(x) + x',
      equationCaption: 'Residual shortcut connection',
      diagramId: 'dl6-fig1',
    ),
    TheorySection(
      'Representations change with depth',
      'Early activations respond to local edges, colours, and textures. Intermediate activations combine these into parts and patterns; later activations encode increasingly semantic structures.',
      equation: '71×71×192 → 17×17×1088 → 8×8×2080',
      equationCaption: 'Feature tensor shapes across the supplied stages',
    ),
    TheorySection(
      'Channels and feature maps',
      'A convolutional channel is a learned feature detector. The supplied montage selects 16 high-variance channels and scales each for display; each tile is a visualization of one saved activation map.',
      equation: 'A ∈ ℝᴴˣᵂˣᶜ',
      equationCaption: 'Activation tensor with height, width, and channels',
    ),
    TheorySection(
      'Precomputed inference results',
      'This lab displays saved outputs generated with pretrained ImageNet weights. The sample predictions and feature montages are not calculated on the device, so the interface identifies them as precomputed.',
      equation: 'x → pretrained network → saved activations and top-5 scores',
      equationCaption: 'Offline extraction pipeline',
    ),
  ],
  glossary: [
    GlossaryTerm(
      'Inception Module',
      'Parallel multi-scale 1x1, 3x3, and 5x5 convolution branches concatenated along channels.',
    ),
    GlossaryTerm(
      'Residual Skip',
      'Shortcut y = F(x) + x preserving gradient flow in very deep networks.',
    ),
    GlossaryTerm(
      'Channel Montage',
      'Grid image displaying the highest-variance activation channels of a layer.',
    ),
    GlossaryTerm(
      'Precomputed Demonstration',
      'Honesty label indicating static offline-extracted model artifacts rather than live inference.',
    ),
  ],
  preTest: [
    Question(
      'What is the purpose of an Inception module?',
      [
        'Combine parallel multi-scale convolution features',
        'Remove all intermediate activations',
        'Replace every convolution with a dense layer',
        'Sort channels by class label',
      ],
      0,
      'Inception modules process features through parallel branches and combine the outputs.',
    ),
    Question(
      'What does a residual shortcut typically do?',
      [
        'Adds the input to a transformed branch',
        'Drops every second layer',
        'Sets all weights to zero',
        'Changes the image labels',
      ],
      0,
      'A residual connection adds the branch output to the original input.',
    ),
    Question(
      'Which features are commonly represented in early convolutional layers?',
      [
        'Edges and textures',
        'Whole-scene captions only',
        'Class probabilities only',
        'Optimizer moments',
      ],
      0,
      'Early layers preserve spatial detail and detect lower-level visual patterns.',
    ),
    Question(
      'What does the channel dimension of a feature tensor represent?',
      [
        'Distinct learned feature maps',
        'The number of input images',
        'The model’s training epochs',
        'The pixel colour range',
      ],
      0,
      'Each channel contains a spatial activation map for a learned feature.',
    ),
    Question(
      'Are the displayed DL-8 outputs computed live on the device?',
      [
        'No, they are precomputed saved results',
        'Yes, by a TFLite model in this lab',
        'Only the top-5 scores are live',
        'Only the early layer is live',
      ],
      0,
      'The lab uses saved activations and predictions and labels them as precomputed.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose an ImageNet example',
      'Select a sample thumbnail and inspect its source file and saved top-5 predictions.',
    ),
    ProcedureStep(
      'Select a network depth',
      'Choose early, middle, or late layers to update the layer information and montage.',
    ),
    ProcedureStep(
      'Inspect the feature map',
      'Read the feature tensor dimensions, total channel count, and displayed channel indices.',
    ),
    ProcedureStep(
      'Compare stages',
      'Move between depths and observe how spatial dimensions shrink while channel count grows.',
    ),
    ProcedureStep(
      'Interpret the model output',
      'Relate the top-5 predictions and activation patterns to the selected image, remembering that these are precomputed results.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How are Inception branch outputs combined?',
      [
        'Concatenated across channels',
        'Averaged into one pixel',
        'Converted to labels before convolution',
        'Discarded after each branch',
      ],
      0,
      'The branches capture different receptive fields and their outputs are concatenated along channels.',
    ),
    Question(
      'In y = F(x) + x, what is x?',
      [
        'The shortcut input to the residual block',
        'The class probability',
        'The number of channels',
        'The learning rate',
      ],
      0,
      'The input is added back to the residual transformation F(x).',
    ),
    Question(
      'Why are residual connections useful in deep networks?',
      [
        'They provide a shortcut for information and gradients',
        'They remove all nonlinearities',
        'They guarantee perfect classification',
        'They replace the training data',
      ],
      0,
      'The shortcut helps information and gradients flow through deep stacks.',
    ),
    Question(
      'What does a shape such as 71 × 71 × 192 describe?',
      [
        'Height, width, and channels',
        'Batch size, classes, and epochs',
        'Image file size, depth, and labels',
        'Loss, accuracy, and probability',
      ],
      0,
      'The tensor shape gives the spatial height and width followed by channel count.',
    ),
    Question(
      'Which supplied stage has the largest spatial map?',
      ['Early: 71 × 71', 'Middle: 17 × 17', 'Late: 8 × 8', 'All are the same'],
      0,
      'The early stage retains a 71-by-71 spatial resolution.',
    ),
    Question(
      'What trend is shown across early, middle, and late feature tensors?',
      [
        'Spatial resolution decreases while channels increase',
        'Both spatial resolution and channels always decrease',
        'Channels stay fixed at 192',
        'The tensors become RGB images',
      ],
      0,
      'The provided shapes contract spatially while channel count expands from 192 to 2080.',
    ),
    Question(
      'What is a feature-map montage in this lab?',
      [
        'A visualization of selected activation channels',
        'A live video of model training',
        'A table of optimizer gradients',
        'A resized copy of the input only',
      ],
      0,
      'Each montage displays 16 selected channels from a saved layer activation.',
    ),
    Question(
      'Why are channels individually scaled in the displayed montage?',
      [
        'To make their activation patterns visible',
        'To change the saved model weights',
        'To normalize the top-5 scores',
        'To increase the tensor dimensions',
      ],
      0,
      'Per-channel scaling helps visualize activation structure when ranges vary.',
    ),
    Question(
      'What does a precomputed label communicate?',
      [
        'The output is a saved result, not live inference',
        'The image has no prediction',
        'The model uses random weights',
        'The feature map is generated by a user',
      ],
      0,
      'The label makes clear that outputs were extracted ahead of time.',
    ),
    Question(
      'What does the top-5 list show?',
      [
        'Five highest saved class predictions and scores',
        'Five highest-weight channels only',
        'Five network layers',
        'Five training batches',
      ],
      0,
      'Each sample includes the five highest ImageNet prediction labels with their probabilities.',
    ),
  ],
  references: [
    Reference(
      'Inception-v4, Inception-ResNet and the Impact of Residual Connections on Learning',
      'Szegedy et al. (2017). AAAI.',
    ),
    Reference(
      'Deep Residual Learning for Image Recognition',
      'He et al. (2016). Proceedings of CVPR.',
    ),
    Reference(
      'Going Deeper with Convolutions',
      'Szegedy et al. (2015). Proceedings of CVPR.',
    ),
  ],
);
