import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_7_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai7Simulation();

/// AI-7 — Independent experiment unit.
/// Aligned to website `Pose.tsx` (Pose Estimation with PoseNet).
const Experiment ai7Experiment = Experiment(
  id: 46,
  code: 'AI-7',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-7-propositional-logic-and-bayesian-belief-networks',
  title: 'Pose Estimation (PoseNet)',
  tagline: 'Inspect COCO-17 keypoints, heatmaps, and joint angles',
  level: 'Advanced',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.accessibility_new_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'To run a pose model representation, see how keypoints, confidence scores and heat maps become a skeleton, and compute a joint angle.',
  outcomes: [
    'Define keypoints, skeleton, confidence score and heat map.',
    'Explain how a bottom-up model such as PoseNet finds keypoints with heat maps and offsets.',
    'Choose a minimum-confidence threshold and explain its effect.',
    'Compute a joint angle from three keypoints.',
    'Name the main limits of 2D pose estimation and the newer models that replace PoseNet.',
  ],
  prerequisites: ['DL-5'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Keypoint', 'Detected body joint represented as (x, y, confidence score) in [0, 1].'),
    GlossaryTerm('Heat Map', 'Coarse 17×17 grid output giving the probability that a keypoint lies at each cell.'),
    GlossaryTerm('Offset Vector', 'Sub-cell (dx, dy) displacement refining the grid cell to an exact pixel position.'),
    GlossaryTerm('Joint Angle', 'Angle θ = arccos((u · v) / (|u||v|)) computed from a joint and its two neighbours.'),
  ],
  theory: [
    TheorySection(
      '1. What pose estimation does',
      'Pose estimation locates the joints of a person in an image or video frame. Each joint is a keypoint with an x position, a y position and a confidence score. Related keypoints are joined by edges to form a skeleton.\n\nPoseNet uses the 17 keypoints of the COCO dataset: nose, left and right eyes, ears, shoulders, elbows, wrists, hips, knees and ankles.',
      equation: 'Keypoint = (x, y, score),   score ∈ [0, 1]',
    ),
    TheorySection(
      '2. How PoseNet finds keypoints',
      'PoseNet runs a convolutional backbone (MobileNet or ResNet) on the input image and outputs two tensors on a coarse grid:\n\n• Heat map: probability score that each keypoint type lies in each grid cell.\n• Offset vectors: small (dx, dy) refining the cell center to exact pixel coordinates.\n\nA lower output stride produces a finer grid and better accuracy at higher compute cost.',
      equation: 'Grid size = (input − 1) / stride + 1   (257, 16 → 17×17)',
    ),
    TheorySection(
      '3. Confidence and the threshold',
      'A minimum-confidence threshold hides keypoints below it. A high threshold shows only reliable joints but leaves gaps; a low threshold shows more joints including false positives. Occluded or blurred joints usually receive low confidence.',
    ),
    TheorySection(
      '4. Joint angles',
      'A joint angle uses three keypoints: the joint itself (e.g. elbow) and its two neighbours (shoulder and wrist). With vectors u = shoulder − elbow and v = wrist − elbow:\n\nA straight arm gives θ ≈ 180°, while a bent arm gives a smaller angle.',
      equation: 'θ = arccos( (u · v) / (|u| |v|) )',
    ),
    TheorySection(
      '5. Accuracy metrics & newer models',
      '• PCK (Percentage of Correct Keypoints): fraction within a target distance of ground truth.\n• OKS (Object Keypoint Similarity): COCO scale-normalized similarity metric in [0, 1].\n• Newer models: MoveNet (17 keypoints, very fast), BlazePose (33 keypoints), OpenPose, and HRNet.',
    ),
    TheorySection(
      'Worked example',
      'Cell column 8, row 5 with stride 16 is pixel (128, 80). Offset (+6, −4) moves it to (134, 76).\nFor elbow (0,0), shoulder (1,0), wrist (1,1): u=(1,0), v=(1,1), u·v=1, |u|=1, |v|=√2 → cos θ = 0.707 → θ = 45°.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with the Standing preset and minimum confidence 0.50.',
      'Observe how all 17 COCO keypoints and skeleton edges appear.',
    ),
    ProcedureStep(
      'Switch to the Occluded preset and lower the threshold to 0.20, then raise it to 0.80.',
      'Note which hidden joints disappear or reappear.',
    ),
    ProcedureStep(
      'Select R Elbow in the dropdown and inspect its 17×17 heatmap and offset equation.',
      'Confirm that pixel = cell × 16 + (dx, dy).',
    ),
    ProcedureStep(
      'Switch between Standing, Squat, and Waving presets.',
      'Compare the live Right Elbow and Right Knee joint angles.',
    ),
    ProcedureStep(
      'Drag the wrist or knee joint directly on the canvas.',
      'Watch the skeleton, heatmap center, and joint angle update live.',
    ),
  ],
  preTest: [
    Question(
      'Pose estimation finds',
      [
        'the colour of clothing',
        'the speed of the camera',
        'the person’s name',
        'the positions of body joints (keypoints)',
      ],
      3,
      'It locates body keypoints.',
    ),
    Question(
      'A keypoint output has',
      ['x, y and a confidence score', 'only a label', 'only a colour', 'a sound'],
      0,
      'Position and score.',
    ),
    Question(
      'The skeleton is drawn by',
      ['deleting keypoints', 'colouring the image', 'joining related keypoints with lines', 'cropping the image'],
      2,
      'Edges connect joints.',
    ),
    Question(
      'A minimum-confidence threshold',
      ['trains the model', 'hides keypoints with a score below it', 'rotates the image', 'makes the image sharper'],
      1,
      'Low-score keypoints are not shown.',
    ),
    Question(
      'The input to PoseNet is',
      ['a sound clip', 'a text file', 'an image or a video frame', 'a table'],
      2,
      'It processes pictures.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'PoseNet, as in the COCO set, detects how many keypoints?',
      ['5', '10', '17', '33'],
      2,
      'COCO has 17 keypoints.',
    ),
    Question(
      'A confidence score lies between',
      ['0 and 1', '−1 and 1', '0 and 100', '1 and 10'],
      0,
      'It is a probability-like score.',
    ),
    Question(
      'The elbow joint lies between the',
      ['knee and ankle', 'hip and knee', 'nose and ear', 'shoulder and wrist'],
      3,
      'Elbow connects upper arm and forearm.',
    ),
    Question(
      'A heat map shows',
      ['the colour of the image', 'where a keypoint is likely to be', 'the temperature of the room', 'the number of people'],
      1,
      'High values mark likely positions.',
    ),
    Question(
      'Raising the minimum confidence generally',
      ['shows fewer keypoints', 'shows more keypoints', 'has no effect', 'rotates the skeleton'],
      0,
      'Fewer joints pass the threshold.',
    ),
    Question(
      'A pretrained model is',
      ['a decision tree', 'trained live in the lab', 'untrained', 'trained on a large dataset beforehand'],
      3,
      'The lab uses fixed weights.',
    ),
    Question(
      'A multi-person model',
      ['draws no skeleton', 'works only on one person', 'finds more than one pose in an image', 'needs no image'],
      2,
      'It handles several people.',
    ),
    Question(
      'A joint angle is computed from',
      ['one keypoint', 'three keypoints', 'seventeen keypoints', 'the image size'],
      1,
      'The joint and its two neighbours.',
    ),
    Question(
      'In the lab, only the model’s',
      ['inference runs live', 'training runs live', 'data collection runs live', 'labelling runs live'],
      0,
      'The model is pretrained.',
    ),
    Question(
      'Which one is a COCO keypoint?',
      ['Belly button', 'Left ankle', 'Top of head', 'Mid spine'],
      1,
      'Left ankle is one of the 17.',
    ),
  ],
  references: [
    Reference('Papandreou et al. (2017). Towards accurate multi-person pose estimation in the wild.', 'CVPR, pp. 4903–4911'),
    Reference('Cao et al. (2021). OpenPose: Realtime Multi-Person 2D Pose Estimation using Part Affinity Fields.', 'IEEE TPAMI 43(1):172–186'),
    Reference('Bazarevsky et al. (2020). BlazePose: On-device Real-time Body Pose Tracking.', 'arXiv:2006.10204'),
    Reference('Sun et al. (2019). Deep High-Resolution Representation Learning (HRNet).', 'CVPR, pp. 5693–5703'),
    Reference('Lin et al. (2014). Microsoft COCO: Common Objects in Context.', 'ECCV, pp. 740–755'),
  ],
);
