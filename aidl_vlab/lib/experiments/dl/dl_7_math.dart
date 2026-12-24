import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../services/tflite_service.dart';

const dl7ModelPath = 'assets/models/dl9/dl9_tiny_mlm_fp16.tflite';
const dl7VocabAsset = 'assets/data/dl9/dl9_vocab.json';
const dl7ExamplesAsset = 'assets/data/dl9/dl9_examples.json';
const dl7AttentionHeads = 4;
const dl7AttentionSequenceLength = 12;

class Dl7Vocabulary {
  final List<String> tokens;
  final int padId;
  final int maskId;
  final int clsId;
  final int sepId;
  final int unkId;
  final int maxLength;

  const Dl7Vocabulary({
    required this.tokens,
    required this.padId,
    required this.maskId,
    required this.clsId,
    required this.sepId,
    required this.unkId,
    required this.maxLength,
  });

  int get size => tokens.length;
}

class Dl7Example {
  final String text;
  final List<int> ids;
  final String note;

  const Dl7Example({required this.text, required this.ids, required this.note});
}

class Dl7Assets {
  final Dl7Vocabulary vocabulary;
  final List<Dl7Example> examples;

  const Dl7Assets({required this.vocabulary, required this.examples});
}

class Dl7EncodedSentence {
  final List<int> ids;
  final List<String> tokens;
  final int maskedPosition;

  const Dl7EncodedSentence({
    required this.ids,
    required this.tokens,
    required this.maskedPosition,
  });

  Int32List get inputIds => Int32List.fromList(ids);
}

class Dl7Prediction {
  final int index;
  final String token;
  final double score;
  final double probability;

  const Dl7Prediction({
    required this.index,
    required this.token,
    required this.score,
    required this.probability,
  });
}

class Dl7ModelOutput {
  final List<double> logits;
  final List<double> attention;

  const Dl7ModelOutput({required this.logits, required this.attention});
}

Future<Dl7Assets> loadDl7Assets() async {
  final contents = await Future.wait([
    rootBundle.loadString(dl7VocabAsset),
    rootBundle.loadString(dl7ExamplesAsset),
  ]);
  final vocabJson = jsonDecode(contents[0]);
  final examplesJson = jsonDecode(contents[1]);
  if (vocabJson is! Map<String, dynamic> ||
      examplesJson is! Map<String, dynamic>) {
    throw const FormatException(
      'DL-9 vocabulary and examples must be objects.',
    );
  }

  final rawTokens = vocabJson['tokens'];
  if (rawTokens is! List<dynamic> ||
      rawTokens.any((token) => token is! String)) {
    throw const FormatException('DL-9 vocabulary tokens must be strings.');
  }
  final vocabulary = Dl7Vocabulary(
    tokens: List<String>.unmodifiable(rawTokens.cast<String>()),
    padId: _requiredInt(vocabJson, 'pad_id'),
    maskId: _requiredInt(vocabJson, 'mask_id'),
    clsId: _requiredInt(vocabJson, 'cls_id'),
    sepId: _requiredInt(vocabJson, 'sep_id'),
    unkId: _requiredInt(vocabJson, 'unk_id'),
    maxLength: _requiredInt(vocabJson, 'max_len'),
  );
  _validateVocabulary(vocabulary);

  final rawExamples = examplesJson['examples'];
  if (rawExamples is! List<dynamic>) {
    throw const FormatException('DL-9 examples must be an array.');
  }
  final examples = <Dl7Example>[];
  for (final item in rawExamples) {
    if (item is! Map<String, dynamic> ||
        item['text'] is! String ||
        item['ids'] is! List<dynamic>) {
      throw const FormatException('A DL-9 example is missing text or ids.');
    }
    final ids = (item['ids'] as List<dynamic>)
        .map((value) {
          if (value is! int) {
            throw const FormatException(
              'DL-9 example token IDs must be integers.',
            );
          }
          return value;
        })
        .toList(growable: false);
    if (ids.length != vocabulary.maxLength ||
        ids.any((id) => id < 0 || id >= vocabulary.size)) {
      throw const FormatException(
        'A DL-9 example does not match the vocabulary sequence shape.',
      );
    }
    examples.add(
      Dl7Example(
        text: item['text'] as String,
        ids: List.unmodifiable(ids),
        note: item['note']?.toString() ?? '',
      ),
    );
  }
  if (examples.isEmpty) {
    throw const FormatException('DL-9 requires at least one example.');
  }
  return Dl7Assets(
    vocabulary: vocabulary,
    examples: List.unmodifiable(examples),
  );
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('DL-9 vocabulary field "$key" must be an integer.');
  }
  return value;
}

void _validateVocabulary(Dl7Vocabulary vocabulary) {
  if (vocabulary.size != 56 || vocabulary.maxLength != 12) {
    throw FormatException(
      'Expected a 56-token vocabulary and 12-token sequences; found '
      '${vocabulary.size} tokens and max_len=${vocabulary.maxLength}.',
    );
  }
  final specialIds = [
    vocabulary.padId,
    vocabulary.maskId,
    vocabulary.clsId,
    vocabulary.sepId,
    vocabulary.unkId,
  ];
  if (specialIds.any((id) => id < 0 || id >= vocabulary.size) ||
      vocabulary.tokens[vocabulary.padId] != '[PAD]' ||
      vocabulary.tokens[vocabulary.maskId] != '[MASK]' ||
      vocabulary.tokens[vocabulary.clsId] != '[CLS]' ||
      vocabulary.tokens[vocabulary.sepId] != '[SEP]' ||
      vocabulary.tokens[vocabulary.unkId] != '[UNK]') {
    throw const FormatException(
      'DL-9 special token IDs do not match the vocabulary.',
    );
  }
}

Dl7EncodedSentence encodeDl7Sentence(
  String sentence,
  Dl7Vocabulary vocabulary,
) {
  final words = sentence
      .toLowerCase()
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);
  final wordIds = <String, int>{
    for (var index = 0; index < vocabulary.tokens.length; index++)
      vocabulary.tokens[index].toLowerCase(): index,
  };
  final contentIds = words.map((word) {
    if (word == '[mask]') return vocabulary.maskId;
    return wordIds[word] ?? vocabulary.unkId;
  });
  final ids = <int>[
    vocabulary.clsId,
    ...contentIds,
    vocabulary.sepId,
  ].take(vocabulary.maxLength).toList();
  while (ids.length < vocabulary.maxLength) {
    ids.add(vocabulary.padId);
  }
  final tokens = ids.map((id) => vocabulary.tokens[id]).toList(growable: false);
  return Dl7EncodedSentence(
    ids: List.unmodifiable(ids),
    tokens: List.unmodifiable(tokens),
    maskedPosition: ids.indexOf(vocabulary.maskId),
  );
}

List<Dl7Prediction> predictDl7MaskedToken({
  required List<double> logits,
  required Dl7Vocabulary vocabulary,
  required int maskedPosition,
  required int topCount,
}) {
  final expected = vocabulary.maxLength * vocabulary.size;
  if (logits.length != expected) {
    throw ArgumentError(
      'Expected $expected logits for the sequence and vocabulary; '
      'received ${logits.length}.',
    );
  }
  if (maskedPosition < 0 || maskedPosition >= vocabulary.maxLength) {
    throw RangeError.range(
      maskedPosition,
      0,
      vocabulary.maxLength - 1,
      'maskedPosition',
    );
  }
  if (topCount < 1 || topCount > vocabulary.size) {
    throw RangeError.range(topCount, 1, vocabulary.size, 'topCount');
  }
  final start = maskedPosition * vocabulary.size;
  final row = logits.sublist(start, start + vocabulary.size);
  if (row.any((score) => !score.isFinite)) {
    throw ArgumentError('Masked-token logits must all be finite.');
  }
  final probabilities = softmaxDl7(row, temperature: 1);
  final ranked =
      List<Dl7Prediction>.generate(
        vocabulary.size,
        (index) => Dl7Prediction(
          index: index,
          token: vocabulary.tokens[index],
          score: row[index],
          probability: probabilities[index],
        ),
      )..sort((a, b) {
        final scoreOrder = b.score.compareTo(a.score);
        if (scoreOrder != 0) {
          return scoreOrder;
        }
        return a.index.compareTo(b.index);
      });
  return List.unmodifiable(ranked.take(topCount));
}

List<List<double>> dl7AttentionMatrix({
  required List<double> attention,
  required int head,
  required double temperature,
}) {
  final matrixSize = dl7AttentionSequenceLength * dl7AttentionSequenceLength;
  final expected = dl7AttentionHeads * matrixSize;
  if (attention.length != expected) {
    throw ArgumentError(
      'Expected $expected attention values; received ${attention.length}.',
    );
  }
  if (head < 0 || head >= dl7AttentionHeads) {
    throw RangeError.range(head, 0, dl7AttentionHeads - 1, 'head');
  }
  if (!temperature.isFinite || temperature <= 0) {
    throw ArgumentError.value(temperature, 'temperature', 'Must be positive.');
  }
  final start = head * matrixSize;
  final rows = <List<double>>[];
  for (var row = 0; row < dl7AttentionSequenceLength; row++) {
    final rowStart = start + row * dl7AttentionSequenceLength;
    rows.add(
      List.unmodifiable(
        softmaxDl7(
          attention.sublist(rowStart, rowStart + dl7AttentionSequenceLength),
          temperature: temperature,
        ),
      ),
    );
  }
  return List.unmodifiable(rows);
}

List<double> softmaxDl7(List<double> values, {required double temperature}) {
  if (values.isEmpty) {
    throw ArgumentError('Softmax requires at least one value.');
  }
  if (!temperature.isFinite || temperature <= 0) {
    throw ArgumentError.value(temperature, 'temperature', 'Must be positive.');
  }
  if (values.any((value) => !value.isFinite)) {
    throw ArgumentError('Softmax values must all be finite.');
  }
  final scaled = values.map((value) => value / temperature).toList();
  final maximum = scaled.reduce((a, b) => a > b ? a : b);
  final exponentials = scaled
      .map((value) => math.exp(value - maximum))
      .toList();
  final total = exponentials.reduce((sum, value) => sum + value);
  return exponentials.map((value) => value / total).toList(growable: false);
}

Dl7ModelOutput parseDl7Outputs(List<TfliteTensorOutput> outputs) {
  List<double>? logits;
  List<double>? attention;
  for (final output in outputs) {
    if (output.data.length == dl7AttentionSequenceLength * 56) {
      if (logits != null) {
        throw StateError('The model returned multiple token-logit outputs.');
      }
      logits = output.data;
    } else if (output.data.length ==
        dl7AttentionHeads *
            dl7AttentionSequenceLength *
            dl7AttentionSequenceLength) {
      if (attention != null) {
        throw StateError('The model returned multiple attention outputs.');
      }
      attention = output.data;
    }
  }
  if (logits == null || attention == null) {
    final sizes = outputs.map((output) => output.data.length).join(', ');
    throw StateError(
      'Expected 672 logits and 576 attention values; model returned sizes: $sizes.',
    );
  }
  if (logits.any((value) => !value.isFinite) ||
      attention.any((value) => !value.isFinite)) {
    throw StateError('Transformer outputs contain non-finite values.');
  }
  return Dl7ModelOutput(
    logits: List.unmodifiable(logits),
    attention: List.unmodifiable(attention),
  );
}

String substituteDl7Prediction({
  required String sentence,
  required int maskedPosition,
  required String token,
}) {
  final words = sentence.trim().split(RegExp(r'\s+'));
  final wordPosition = maskedPosition - 1;
  if (wordPosition < 0 || wordPosition >= words.length) {
    throw RangeError.range(wordPosition, 0, words.length - 1, 'wordPosition');
  }
  words[wordPosition] = token;
  return words.join(' ');
}
