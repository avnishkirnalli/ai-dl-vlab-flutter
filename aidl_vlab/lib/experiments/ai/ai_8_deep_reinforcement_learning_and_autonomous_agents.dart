import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_8_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai8Simulation();

/// AI-8 — Independent experiment unit.
/// Aligned to website `YoloSim.tsx` (Object Detection with YOLO).
const Experiment ai8Experiment = Experiment(
  id: 47,
  code: 'AI-8',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-8-deep-reinforcement-learning-and-autonomous-agents',
  title: 'Object Detection with YOLO',
  tagline: 'Explore grid boxes, confidence filtering, IoU, and NMS',
  level: 'Advanced',
  topic: 'Artificial Intelligence',
  minutes: 30,
  icon: Icons.center_focus_strong_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'To see how a single pass of YOLO predicts boxes, object scores and classes on a grid, and how the confidence threshold, IoU and non-maximum suppression decide the final detections.',
  outcomes: [
    'Explain the difference between classification and object detection.',
    'Describe the YOLO grid, box predictions, objectness score and class probabilities.',
    'Compute IoU for two boxes.',
    'Apply confidence filtering and non-maximum suppression (NMS) by hand.',
    'Compute precision, recall and explain mAP; know the recent NMS-free YOLO versions.',
  ],
  prerequisites: ['DL-5', 'DL-6'],
  unlocks: [],
  glossary: [
    GlossaryTerm('YOLO Grid', 'S×S spatial grid where the cell containing an object center predicts bounding boxes and class scores.'),
    GlossaryTerm('IoU', 'Intersection over Union: area(A ∩ B) / area(A ∪ B), ranging from 0 (disjoint) to 1 (identical).'),
    GlossaryTerm('NMS', 'Non-Maximum Suppression: keeps the highest-scoring box and removes overlapping same-class duplicates.'),
    GlossaryTerm('mAP', 'Mean Average Precision averaged across classes and IoU thresholds.'),
  ],
  theory: [
    TheorySection(
      '1. From classification to detection',
      'Image classification outputs one label for a whole image. Object detection locates every object and predicts a bounding box, class label, and confidence score. YOLO treats detection as a single regression pass through one network, enabling real-time video speeds.',
    ),
    TheorySection(
      '2. The YOLO grid',
      'The image is divided into an S × S grid. The cell containing an object’s centre predicts B boxes (x, y, w, h, objectness) and C class probabilities.',
      equation: 'Box confidence = objectness × class probability',
      equationCaption: 'YOLOv1 uses 7×7×(2·5 + 20) = 1,470 outputs.',
    ),
    TheorySection(
      '3. Intersection over Union (IoU)',
      'IoU measures box overlap for training matches, NMS duplicate suppression, and evaluation correctness. It equals 1 for identical boxes and 0 for disjoint boxes.',
      equation: 'IoU = area(A ∩ B) / (area(A) + area(B) − area(A ∩ B))',
    ),
    TheorySection(
      '4. Confidence filtering and NMS',
      '1. Discard boxes with score below the confidence threshold.\n2. Sort remaining boxes of each class by score descending.\n3. Keep the highest-scoring box and remove any box whose IoU with it exceeds the NMS IoU threshold.\n4. Repeat until no boxes remain.',
    ),
    TheorySection(
      '5. Evaluating a detector',
      'A detection is a true positive (TP) if its class matches and IoU with ground truth meets a threshold (often 0.5). AP is the area under the precision–recall curve for one class; mAP averages AP across classes.',
      equation: 'Precision = TP / (TP + FP),   Recall = TP / (TP + FN)',
    ),
    TheorySection(
      '6. The YOLO family and recent changes',
      'YOLOv1–v3 established single-stage multi-scale detection. Later versions (v4, v5, v7, v8, v9, YOLO11) refined backbones and anchor-free heads. YOLOv10 and YOLO26 introduced end-to-end NMS-free inference using one-to-one assignment, similar in spirit to DETR.',
    ),
    TheorySection(
      'Worked example',
      'A = (0,0)–(4,4) and B = (2,2)–(6,6): overlap = 2×2 = 4, union = 16 + 16 − 4 = 28 → IoU = 4/28 ≈ 0.14.\nWith B1 (0.90), B2 (0.75, IoU 0.70 with B1), and B3 (0.60, IoU 0.10 with B1), NMS at IoU 0.5 keeps B1 and B3.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select a sample scene (Street Scene, Workspace Desk, or Park & Pets).',
      'Switch to 1. Raw to inspect all grid predictions before filtering.',
    ),
    ProcedureStep(
      'Switch to 2. Conf and sweep the Confidence threshold from 0.10 to 0.70.',
      'Note how low-score detections disappear in the preview and decision table.',
    ),
    ProcedureStep(
      'Switch to 3. NMS and compare IoU thresholds of 0.10, 0.50, and 0.90.',
      'Watch duplicate boxes become suppressed or leak through.',
    ),
    ProcedureStep(
      'Toggle Show 7×7 YOLO Grid on and off.',
      'Identify which grid cell contains each object’s center.',
    ),
    ProcedureStep(
      'Drag Box A and Box B in the IoU Sandbox (or tap Align).',
      'Verify IoU ≈ 0 (disjoint), 0.5 (partial), and 1.0 (identical).',
    ),
  ],
  preTest: [
    Question(
      'Object detection gives',
      ['only one label for the image', 'boxes, class labels and scores', 'only colours', 'only the image size'],
      1,
      'It localises and classifies objects.',
    ),
    Question(
      'YOLO stands for',
      ['You Only Learn Once', 'Yet Another Learning Object', 'Your Object Layer Output', 'You Only Look Once'],
      3,
      'It detects in one pass.',
    ),
    Question(
      'IoU measures',
      ['training time', 'image brightness', 'the overlap between two boxes', 'number of classes'],
      2,
      'Intersection over union.',
    ),
    Question(
      'Non-maximum suppression removes',
      ['duplicate overlapping boxes', 'the best box', 'the image', 'the classes'],
      0,
      'It keeps the best box of each overlapping group.',
    ),
    Question(
      'Raising the confidence threshold results in',
      ['more detections', 'no change', 'fewer detections', 'larger boxes'],
      2,
      'Low-score boxes are removed.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'YOLO predicts boxes',
      ['with one forward pass of a network', 'by sliding a classifier over thousands of regions', 'by hand', 'without any network'],
      0,
      'It is a single-stage detector.',
    ),
    Question(
      'In YOLO, the grid cell responsible for an object is the one',
      ['at the top-left', 'chosen at random', 'with the lowest score', 'containing the object’s centre'],
      3,
      'The centre cell predicts the object.',
    ),
    Question(
      'The IoU formula is',
      ['union / intersection', 'intersection × union', 'intersection / union', 'union − intersection'],
      2,
      'Overlap area divided by combined area.',
    ),
    Question(
      'The value of IoU always lies between',
      ['−1 and 1', '0 and 1', '0 and 100', '1 and 10'],
      1,
      'From no overlap to identical boxes.',
    ),
    Question(
      'A box’s confidence score in YOLO is',
      ['the IoU threshold', 'the box area', 'the grid size', 'objectness × class probability'],
      3,
      'It combines two predictions.',
    ),
    Question(
      'NMS keeps',
      ['the lowest-scoring box', 'the highest-scoring box in an overlapping group', 'all boxes', 'the largest box'],
      1,
      'It suppresses lower-scoring overlaps.',
    ),
    Question(
      'A bounding box is usually described by',
      ['x, y, width and height (or two corners)', 'colour and size', 'only its centre', 'its class only'],
      0,
      'These numbers fix the rectangle.',
    ),
    Question(
      'In the lab, the two draggable boxes show',
      ['the training loss', 'the class names', 'IoU computed live', 'the grid size'],
      2,
      'The overlap changes as you drag.',
    ),
    Question(
      'Compared with classification, detection also',
      ['gives one label', 'ignores the class', 'uses no image', 'finds where each object is and can find many objects'],
      3,
      'It adds localisation.',
    ),
    Question(
      'mAP stands for',
      ['maximum accuracy percent', 'mean absolute prediction', 'mean average precision', 'minimum area per prediction'],
      2,
      'Mean of AP over the classes.',
    ),
  ],
  references: [
    Reference('Redmon, Divvala, Girshick & Farhadi (2016). You Only Look Once (YOLO).', 'CVPR, pp. 779–788'),
    Reference('Redmon & Farhadi (2017/2018). YOLO9000 / YOLOv3.', 'CVPR / arXiv:1804.02767'),
    Reference('Neubeck & Van Gool (2006). Efficient Non-Maximum Suppression.', 'ICPR, pp. 850–855'),
    Reference('Rezatofighi et al. (2019). Generalized Intersection over Union (GIoU).', 'CVPR, pp. 658–666'),
    Reference('Lin et al. (2014). Microsoft COCO.', 'ECCV, pp. 740–755'),
  ],
);
