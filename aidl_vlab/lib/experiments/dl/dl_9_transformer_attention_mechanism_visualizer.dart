import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'dl_7_sim.dart';

/// DL-9 — Independent experiment unit.
/// Live masked-language inference and self-attention visualization.
const Experiment dl9Experiment = Experiment(
  id: 39,
  code: 'DL-7',
  stage: StageId.dl,
  simStatus: SimStatus.live,
  slug: 'dl-9-transformer-attention-mechanism-visualizer',
  title: 'Attention Mechanism Visualizer',
  tagline: 'Predict [MASK] tokens and inspect 4 attention heads',
  level: 'Advanced',
  topic: 'Deep Learning',
  minutes: 30,
  icon: Icons.hub_outlined,
  gradient: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  aim: 'Run a live TFLite Tiny Masked Language Model ([1,12] tokens) to predict [MASK] words and visualize 4 self-attention heads with adjustable temperature.',
  outcomes: [
    'Tokenize text with [CLS], [MASK], [SEP], [PAD], and [UNK] IDs into fixed-length sequences',
    'Predict masked tokens from contextual transformer logits and substitute predictions',
    'Inspect how attention temperature sharpens or softens 12x12 head weights',
  ],
  prerequisites: ['MA-1', 'SC-4', 'DL-4'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Self-Attention',
      'Mechanism weighting every token against all others via scaled dot-product similarity.',
    ),
    GlossaryTerm(
      'Masked LM ([MASK])',
      'Pretraining task predicting hidden tokens from bidirectional context.',
    ),
    GlossaryTerm(
      'Attention Head',
      'Independent projection subspace capturing distinct syntactic or semantic relations.',
    ),
    GlossaryTerm(
      'Temperature',
      'Softmax scaling divisor controlling attention sharpness vs uniformity.',
    ),
  ],
  theory: [
    TheorySection(
      'Scaled dot-product attention',
      'Each query compares with all keys. Scores are scaled by the key dimension before softmax normalization, then used to combine value vectors.',
      equation: 'Attention(Q,K,V) = softmax(QKᵀ / √dₖ)V',
      equationCaption: 'Scaled dot-product attention',
      diagramId: 'dl7-fig1',
    ),
    TheorySection(
      'Masked language modelling',
      'A masked language model replaces one word with [MASK] and uses both left and right context to predict the hidden token from its vocabulary.',
      equation: 'P(wₘ | w₁,…,[MASK],…,wₙ)',
      equationCaption: 'Context-conditioned masked-token prediction',
    ),
    TheorySection(
      'Attention temperature',
      'Temperature divides attention scores before softmax. Lower values concentrate weight on the strongest scores; higher values make the distribution more uniform.',
      equation: 'pᵢ = exp(sᵢ / T) / Σⱼ exp(sⱼ / T)',
      equationCaption: 'Temperature-scaled softmax',
    ),
    TheorySection(
      'Fixed-length tokenization',
      'The input is lowercased and mapped to vocabulary IDs, surrounded by [CLS] and [SEP], truncated to the model limit, and padded with [PAD]. Unknown words use [UNK].',
      equation: 'x = [CLS] + tokens + [SEP] + [PAD]…',
      equationCaption: 'Twelve-position model input',
    ),
  ],
  preTest: [
    Question(
      'What does a masked language model predict?',
      [
        'A hidden token using its surrounding context',
        'The number of words in the vocabulary',
        'The next training batch size',
        'The image resolution',
      ],
      0,
      'A masked LM predicts a hidden token using the visible sentence context.',
    ),
    Question(
      'What does a self-attention row represent?',
      [
        'How one query token weights all key positions',
        'The vocabulary list',
        'A sequence of model layers',
        'The input word lengths',
      ],
      0,
      'Each row contains one query token’s weights over key tokens.',
    ),
    Question(
      'What is the role of [CLS]?',
      [
        'Mark the start of the input sequence',
        'Represent every unknown word',
        'Replace the masked token',
        'Pad all remaining positions',
      ],
      0,
      '[CLS] is inserted at the beginning of each input sequence.',
    ),
    Question(
      'What happens to an out-of-vocabulary word?',
      [
        'It is mapped to [UNK]',
        'It is removed from the sequence',
        'It becomes [SEP]',
        'It is converted to a number of characters',
      ],
      0,
      'Words absent from the bundled vocabulary use the unknown-token ID.',
    ),
    Question(
      'How does lowering attention temperature affect softmax weights?',
      [
        'Makes the distribution sharper',
        'Makes every weight exactly zero',
        'Increases the sequence length',
        'Changes the vocabulary IDs',
      ],
      0,
      'A lower temperature magnifies score differences before softmax.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Type a sentence that includes [MASK], or load a supplied example.',
      'The sentence is tokenized into the model vocabulary.',
    ),
    ProcedureStep(
      'Review the fixed-length token IDs.',
      'The input contains [CLS], [SEP], [PAD], and any required [UNK] or [MASK] tokens.',
    ),
    ProcedureStep(
      'Run the Tiny Transformer.',
      'The bundled FP16 TFLite model returns masked-token logits and four attention heads.',
    ),
    ProcedureStep(
      'Compare the top candidate tokens.',
      'Read their normalized probabilities and select a candidate to replace [MASK].',
    ),
    ProcedureStep(
      'Select an attention head and adjust temperature.',
      'Compare how query-to-key weights change as the softmax temperature changes.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How many token IDs are passed to the Tiny Transformer?',
      ['12', '56', '4', '224'],
      0,
      'The model input is a fixed-length sequence of 12 integer IDs.',
    ),
    Question(
      'How large is the bundled token vocabulary?',
      ['56 tokens', '12 tokens', '1000 tokens', '4 tokens'],
      0,
      'The packaged vocabulary contains 56 tokens.',
    ),
    Question(
      'What is the purpose of [SEP]?',
      [
        'Mark the end of the sentence content',
        'Represent a padding position',
        'Choose the predicted word',
        'Indicate the selected attention head',
      ],
      0,
      '[SEP] is appended after the sentence content before padding.',
    ),
    Question(
      'What does [PAD] do?',
      [
        'Fills unused positions to reach the fixed sequence length',
        'Marks every masked word',
        'Stores the attention temperature',
        'Replaces [CLS]',
      ],
      0,
      'Padding tokens fill the remaining positions in the 12-token input.',
    ),
    Question(
      'How are masked-token candidates ranked?',
      [
        'By descending logits at the masked position',
        'Alphabetically',
        'By token ID ascending only',
        'By attention head number',
      ],
      0,
      'The candidates are sorted by their model logits at the masked position.',
    ),
    Question(
      'How is the candidate probability displayed?',
      [
        'Softmax over the masked-position vocabulary logits',
        'Raw input token ID divided by 56',
        'Mean attention across all heads',
        'The number of padding tokens',
      ],
      0,
      'The UI applies softmax to the logits for the masked position.',
    ),
    Question(
      'How many attention heads are visualized?',
      ['4', '2', '12', '56'],
      0,
      'The output contains four heads arranged as two layers with two heads each.',
    ),
    Question(
      'What happens when temperature increases?',
      [
        'Attention probabilities generally become more uniform',
        'The sequence grows longer',
        'Tokens are sorted by spelling',
        'All scores become integers',
      ],
      0,
      'A higher temperature softens the score distribution.',
    ),
    Question(
      'What does one heatmap cell represent?',
      [
        'A query token’s attention weight for a key token',
        'A vocabulary token’s spelling length',
        'The raw model input ID',
        'A layer’s parameter count',
      ],
      0,
      'Each cell shows one query-to-key attention weight.',
    ),
    Question(
      'Why include padding positions in the attention matrix?',
      [
        'They are part of the fixed 12-position model input',
        'They are additional vocabulary words',
        'They are hidden model layers',
        'They are predicted labels',
      ],
      0,
      'The matrix displays all positions from the fixed-length input, including padding.',
    ),
  ],
  references: [
    Reference(
      'Attention Is All You Need',
      'Vaswani et al., Advances in Neural Information Processing Systems, 2017.',
    ),
    Reference(
      'BERT: Pre-training of Deep Bidirectional Transformers for Language Understanding',
      'Devlin et al., NAACL-HLT, 2019.',
    ),
    Reference(
      'TensorFlow Lite for Flutter',
      'tflite_flutter package documentation and API.',
    ),
  ],
);

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Dl7Simulation();
