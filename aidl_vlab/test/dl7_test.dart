import 'dart:typed_data';

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_7_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_7_sim.dart';
import 'package:aidl_vlab/experiments/dl/dl_7_transformer_attention_mechanism_visualizer.dart';
import 'package:aidl_vlab/services/tflite_service.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTfliteService implements TfliteService {
  String? lastAssetPath;
  Object? lastInput;
  int runCount = 0;

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) async {
    lastAssetPath = assetPath;
    lastInput = input;
    runCount++;
    final logits = List<double>.filled(12 * 56, -5);
    final maskedStart = 4 * 56;
    logits[maskedStart + 18] = 4;
    logits[maskedStart + 55] = 3;
    logits[maskedStart + 19] = 2;
    logits[maskedStart + 24] = 1;
    logits[maskedStart + 45] = 0.5;
    final attention = List<double>.generate(
      4 * 12 * 12,
      (index) => (index % 12) / 12,
    );
    return [
      TfliteTensorOutput(
        name: 'masked_logits',
        shape: const [1, 12, 56],
        data: logits,
      ),
      TfliteTensorOutput(
        name: 'attention_heads',
        shape: const [1, 4, 12, 12],
        data: attention,
      ),
    ];
  }

  @override
  void release(String assetPath) {}

  @override
  void dispose() {}
}

void main() {
  group('DL-7 vocabulary and transformer math', () {
    test(
      'loads bundled vocabulary and examples with matching token IDs',
      () async {
        final assets = await loadDl7Assets();
        expect(assets.vocabulary.size, 56);
        expect(assets.vocabulary.maxLength, 12);
        expect(assets.examples, hasLength(12));
        expect(assets.vocabulary.tokens[assets.vocabulary.maskId], '[MASK]');
        for (final example in assets.examples) {
          expect(
            encodeDl7Sentence(example.text, assets.vocabulary).ids,
            example.ids,
          );
        }
      },
    );

    test('tokenizes special, unknown, padded, and overlength input', () async {
      final vocab = (await loadDl7Assets()).vocabulary;
      final encoded = encodeDl7Sentence(
        'The big foxes [MASK] the apple by the door',
        vocab,
      );
      expect(encoded.ids, [2, 51, 9, 26, 1, 51, 6, 14, 51, 21, 3, 0]);
      expect(encoded.tokens[0], '[CLS]');
      expect(encoded.tokens[4], '[MASK]');
      expect(encoded.tokens.last, '[PAD]');
      expect(encoded.maskedPosition, 4);
      expect(encodeDl7Sentence('a never-seen word [MASK]', vocab).ids, [
        2,
        5,
        4,
        4,
        1,
        3,
        0,
        0,
        0,
        0,
        0,
        0,
      ]);
      final long = encodeDl7Sentence(
        'a big fox sees a dog by the old tree [MASK] apple',
        vocab,
      );
      expect(long.ids, hasLength(12));
      expect(long.tokens.first, '[CLS]');
    });

    test('predicts top logits with stable softmax probabilities', () async {
      final vocab = (await loadDl7Assets()).vocabulary;
      final logits = List<double>.filled(12 * vocab.size, -1);
      logits[4 * vocab.size + 18] = 4;
      logits[4 * vocab.size + 55] = 3;
      final predictions = predictDl7MaskedToken(
        logits: logits,
        vocabulary: vocab,
        maskedPosition: 4,
        topCount: 2,
      );
      expect(predictions.map((item) => item.token), ['chases', 'watches']);
      expect(
        predictions.first.probability,
        greaterThan(predictions.last.probability),
      );
      expect(
        softmaxDl7([1000, 1001], temperature: 1).reduce((a, b) => a + b),
        closeTo(1, 1e-12),
      );
      expect(
        softmaxDl7([1, 0], temperature: 0.2).first,
        greaterThan(softmaxDl7([1, 0], temperature: 2).first),
      );
    });

    test('attention heads normalize every row and validate dimensions', () {
      final values = List<double>.generate(
        4 * 12 * 12,
        (index) => (index % 12).toDouble(),
      );
      final matrix = dl7AttentionMatrix(
        attention: values,
        head: 2,
        temperature: 0.5,
      );
      expect(matrix, hasLength(12));
      expect(matrix.every((row) => row.length == 12), isTrue);
      for (final row in matrix) {
        expect(row.reduce((a, b) => a + b), closeTo(1, 1e-12));
      }
      expect(
        () => dl7AttentionMatrix(attention: values, head: 4, temperature: 1),
        throwsRangeError,
      );
      expect(
        () => dl7AttentionMatrix(attention: values, head: 0, temperature: 0),
        throwsArgumentError,
      );
    });

    test(
      'identifies required model output sizes and substitutes a prediction',
      () {
        final logits = List<double>.filled(12 * 56, 0);
        final attention = List<double>.filled(4 * 12 * 12, 0);
        final output = parseDl7Outputs([
          TfliteTensorOutput(
            name: 'logits',
            shape: const [1, 12, 56],
            data: logits,
          ),
          TfliteTensorOutput(
            name: 'attention',
            shape: const [1, 4, 12, 12],
            data: attention,
          ),
        ]);
        expect(output.logits, hasLength(672));
        expect(output.attention, hasLength(576));
        expect(() => parseDl7Outputs(const []), throwsStateError);
        expect(
          substituteDl7Prediction(
            sentence: 'the big foxes [MASK] the apple',
            maskedPosition: 4,
            token: 'chases',
          ),
          'the big foxes chases the apple',
        );
        expect(
          () => substituteDl7Prediction(
            sentence: 'the sentence',
            maskedPosition: 0,
            token: 'word',
          ),
          throwsRangeError,
        );
      },
    );
  });

  group('DL-7 curriculum and wiring', () {
    test('preserves metadata and provides complete lab content', () {
      expect(dl7Experiment.id, 39);
      expect(dl7Experiment.code, 'DL-7');
      expect(dl7Experiment.stage, StageId.dl);
      expect(
        dl7Experiment.slug,
        'dl-7-transformer-attention-mechanism-visualizer',
      );
      expect(dl7Experiment.simStatus, SimStatus.live);
      expect(dl7Experiment.simulationBuilder, isNotNull);
      expect(dl7Experiment.theory, hasLength(4));
      expect(dl7Experiment.procedure, hasLength(5));
      expect(dl7Experiment.preTest, hasLength(5));
      expect(dl7Experiment.postTest, hasLength(10));
      expect(dl7Experiment.references, hasLength(3));
      expect(dl7Experiment.glossary.map((term) => term.term), [
        'Self-Attention',
        'Masked LM ([MASK])',
        'Attention Head',
        'Temperature',
      ]);

      for (final question in [
        ...dl7Experiment.preTest,
        ...dl7Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('DL-7 transformer UI', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'runs inference and controls at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });
          final assets = await tester.runAsync(loadDl7Assets);
          expect(assets, isNotNull);
          final service = _FakeTfliteService();

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: TfliteServiceScope(
                service: service,
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Dl7Simulation(assets: assets),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Tiny Transformer Explorer'), findsOneWidget);
          expect(find.text('[MASK]'), findsWidgets);
          expect(tester.takeException(), isNull);

          final runButton = find.byKey(const ValueKey('dl7-run'));
          await tester.ensureVisible(runButton);
          await tester.tap(runButton);
          await tester.pumpAndSettle();
          expect(service.lastAssetPath, dl7ModelPath);
          expect(service.lastInput, isA<Int32List>());
          final input = service.lastInput! as Int32List;
          expect(input, hasLength(12));
          expect(input.toList(), [2, 51, 9, 26, 1, 51, 6, 14, 51, 21, 3, 0]);
          expect(
            find.byKey(const ValueKey('dl7-prediction-chases')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('dl7-attention-cell-0-0')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          final secondHead = find.text('Layer 1 · Head 0');
          await tester.ensureVisible(secondHead);
          await tester.tap(secondHead);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final topCount = find.byKey(const ValueKey('dl7-top-count'));
          await tester.ensureVisible(topCount);
          final topCountDropdown = tester.widget<DropdownButton<int>>(topCount);
          topCountDropdown.onChanged!(3);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('dl7-prediction-chases')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('dl7-prediction-watches')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('dl7-prediction-see')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);

          final predictedToken = find.byKey(
            const ValueKey('dl7-prediction-chases'),
          );
          await tester.ensureVisible(predictedToken);
          await tester.tap(predictedToken);
          await tester.pumpAndSettle();
          final sentenceField = find.byKey(
            const ValueKey('dl7-sentence-input'),
          );
          await tester.ensureVisible(sentenceField);
          expect(
            tester.widget<TextField>(sentenceField).controller!.text,
            'the big foxes chases the apple by the door',
          );
          final classify = find.byKey(const ValueKey('dl7-run'));
          await tester.ensureVisible(classify);
          await tester.tap(classify);
          await tester.pumpAndSettle();
          expect(find.textContaining('[MASK] to the sentence'), findsOneWidget);
          expect(service.runCount, 1);
          expect(tester.takeException(), isNull);

          await tester.ensureVisible(sentenceField);
          await tester.enterText(
            sentenceField,
            'the big foxes [MASK] the apple by the door',
          );
          final example = find.byKey(const ValueKey('dl7-example-9'));
          await tester.ensureVisible(example);
          await tester.tap(example);
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(sentenceField).controller!.text,
            'a red horse [MASK] the apple',
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
