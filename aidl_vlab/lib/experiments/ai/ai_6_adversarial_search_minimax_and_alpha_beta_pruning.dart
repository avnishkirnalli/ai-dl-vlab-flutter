import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_6_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai6Simulation();

/// AI-6 — Independent experiment unit.
/// Aligned to website `OcrSim.tsx` (Optical Character Recognition).
const Experiment ai6Experiment = Experiment(
  id: 45,
  code: 'AI-6',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-6-adversarial-search-minimax-and-alpha-beta-pruning',
  title: 'Optical Character Recognition (OCR)',
  tagline: 'Preprocess, binarize, segment, and measure CER / WER',
  level: 'Advanced',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.document_scanner_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'To follow an image of text through cleaning, segmentation and recognition, and to see how blur, noise, skew and thresholds change the recognised text and the character error rate.',
  outcomes: [
    'List the stages of an OCR pipeline.',
    'Convert an image to grayscale and binarize it with a threshold; explain Otsu’s method.',
    'Explain segmentation by projection profiles and why touching characters cause errors.',
    'Explain how a CNN-LSTM-CTC recogniser and a Transformer recogniser read text.',
    'Compute character error rate (CER) and word error rate (WER) from edit distance.',
  ],
  prerequisites: ['DL-5'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Binarization', 'Converting grayscale intensities into ink (≤ T) and background (> T).'),
    GlossaryTerm('Projection Profile', 'Column or row ink counts revealing gaps between characters or text lines.'),
    GlossaryTerm('CER', 'Character Error Rate: Levenshtein edit distance (S+D+I) divided by reference length N.'),
    GlossaryTerm('WER', 'Word Error Rate: edit distance computed at the word level.'),
  ],
  theory: [
    TheorySection(
      '1. The OCR pipeline',
      'Optical character recognition (OCR) turns an image of text into machine-readable characters.\n\nModern systems split the work into a text detector that locates boxes and a recogniser that reads each box. End-to-end Transformer models can read whole lines or pages without explicit character cuts.',
      equation: 'Image → Preprocessing → Segmentation → Recognition → Post-processing',
    ),
    TheorySection(
      '2. Preprocessing',
      '• Grayscale: g = 0.299R + 0.587G + 0.114B gives one intensity (0–255) per pixel.\n• Binarization: with threshold T, a pixel is ink if g ≤ T (dark text on light paper).\n• Otsu’s method: chooses T automatically to maximise between-class variance.\n• Denoising & deskewing: median filters remove specks; deskewing rotates tilted lines back to horizontal.',
      equation: 'Skew drift ≈ line width × tan θ',
    ),
    TheorySection(
      '3. Segmentation',
      'A projection profile sums ink pixels in each column (for characters) or row (for lines). Zero-ink columns indicate gaps.\n\nConnected-component analysis groups ink blobs as candidate characters. Touching or broken characters make explicit cutting fragile.',
    ),
    TheorySection(
      '4. Recognition',
      '• Classical: template matching or hand-crafted features.\n• CRNN + CTC: a CNN extracts features along the line, a BiLSTM reads the sequence, and CTC aligns frames to characters without explicit cuts.\n• Transformer (TrOCR): image encoder + text decoder.',
      equation: 'H H − E E − L L − L − O O  →  HELLO',
    ),
    TheorySection(
      '5. Post-processing and metrics',
      'A dictionary or language model corrects obvious confusions (HELL0 → HELLO). Accuracy is evaluated with Levenshtein edit distance: substitutions (S), deletions (D), and insertions (I).',
      equation: 'CER = (S + D + I) / N,   WER = (S + D + I) / N_words',
    ),
    TheorySection(
      '6. Why OCR fails',
      '• Blur and low resolution merge strokes (≈300 dpi is standard for scanning).\n• Noise and poor thresholds either break thin strokes or turn background into ink.\n• Skew, curved lines, unusual fonts, handwriting, and look-alikes (O/0, l/1, B/8).',
    ),
    TheorySection(
      'Worked example',
      'Gray row [30, 200, 120, 250, 90] with T = 128 gives ink mask [1, 0, 1, 0, 1].\nReference "HELLO WORLD" (11 chars) vs output "HELL0 W0RLD" has 2 substitutions → CER = 2/11 ≈ 0.18 (18%).',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Choose a sample text (HELLO WORLD, OCR LAB 2026, or AI VIRTUAL LAB).',
      'Note the baseline recognised text and CER with default settings.',
    ),
    ProcedureStep(
      'Increase Noise level and watch the grayscale, binarized image, and CER.',
      'Observe random specks filling valleys in the projection profile.',
    ),
    ProcedureStep(
      'Increase Blur radius and note when characters drop or confuse.',
      'Notice how strokes soften and peaks merge.',
    ),
    ProcedureStep(
      'Set Skew angle to ±3° and check the projection profile and CER.',
      'Tilted text lines break clean horizontal alignment.',
    ),
    ProcedureStep(
      'Sweep Threshold (T) from 40 to 220.',
      'Observe dropped strokes below 60 and background ink (# artifacts) above 205.',
    ),
  ],
  preTest: [
    Question(
      'OCR converts',
      [
        'speech to text',
        'text to images',
        'images of text to machine-readable text',
        'audio to video',
      ],
      2,
      'OCR reads text from images.',
    ),
    Question(
      'Binarization turns an image into',
      ['colour', 'audio', '3D', 'two levels, black and white'],
      3,
      'Pixels become ink or background.',
    ),
    Question(
      'Segmentation splits an image into',
      ['lines, words or characters', 'colours', 'layers of a network', 'epochs'],
      0,
      'It finds the text units.',
    ),
    Question(
      'CER measures',
      ['colour accuracy', 'the error rate at character level', 'speed', 'image size'],
      1,
      'Character error rate.',
    ),
    Question(
      'Which condition hurts OCR accuracy most?',
      ['High resolution', 'Clear print', 'Heavy blur and noise', 'Dark text on a white page'],
      2,
      'Blur and noise destroy character shapes.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'The usual order of OCR stages is',
      ['preprocess, segment, recognise', 'recognise, segment, preprocess', 'segment, preprocess, recognise', 'recognise only'],
      0,
      'Clean first, then cut, then read.',
    ),
    Question(
      'A grayscale pixel has',
      ['three colour values', 'a letter', 'only 0 or 1', 'one intensity from 0 to 255'],
      3,
      'Grayscale stores brightness.',
    ),
    Question(
      'In binarization, the threshold is used to',
      ['compress the file', 'rotate the image', 'decide which pixels are ink and which are background', 'recognise letters'],
      2,
      'Pixels are compared with T.',
    ),
    Question(
      'Skew means that',
      ['the image is too bright', 'the text lines are tilted', 'characters are missing', 'the file is large'],
      1,
      'The page is rotated.',
    ),
    Question(
      'Noise in an image is',
      ['the recognised text', 'sharp edges', 'random specks and variations', 'the threshold'],
      2,
      'It is unwanted random variation.',
    ),
    Question(
      'Per-character confidence shows',
      ['how certain the recogniser is about a character', 'the image size', 'the number of lines', 'the threshold'],
      0,
      'It is the model’s probability.',
    ),
    Question(
      'Otsu’s method',
      ['trains a CNN', 'selects a global threshold automatically', 'rotates text', 'removes blur'],
      1,
      'It maximises between-class variance.',
    ),
    Question(
      'In the lab, the recogniser',
      ['is trained live', 'is rule-based only', 'is chosen by the user', 'is pretrained and not trained here'],
      3,
      'The lab runs a fixed model.',
    ),
    Question(
      'Scanning at about 300 dpi instead of 72 dpi generally',
      ['lowers accuracy', 'hides noise', 'has no effect', 'improves accuracy'],
      3,
      'More detail helps the recogniser.',
    ),
    Question(
      'Handwriting is usually harder than print because',
      ['it is colourful', 'shapes vary much more between writers', 'it is larger', 'it has no letters'],
      1,
      'Variation is large.',
    ),
  ],
  references: [
    Reference('Smith (2007). An Overview of the Tesseract OCR Engine.', 'ICDAR, pp. 629–633'),
    Reference('Otsu (1979). A threshold selection method from gray-level histograms.', 'IEEE Trans. SMC 9(1):62–66'),
    Reference('Shi, Bai & Yao (2017). An End-to-End Trainable Neural Network for Image-based Sequence Recognition (CRNN).', 'IEEE TPAMI 39(11):2298–2304'),
    Reference('Graves et al. (2006). Connectionist Temporal Classification (CTC).', 'ICML, pp. 369–376'),
    Reference('Levenshtein (1966). Binary codes capable of correcting deletions, insertions, and reversals.', 'Soviet Physics Doklady 10(8):707–710'),
  ],
);
