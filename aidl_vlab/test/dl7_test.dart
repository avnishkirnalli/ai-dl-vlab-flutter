import 'dart:typed_data';

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_7_cnn_image_classification.dart';
import 'package:aidl_vlab/experiments/dl/dl_5_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_5_sim.dart';
import 'package:aidl_vlab/services/tflite_service.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTfliteService implements TfliteService {
  String? lastAssetPath;
  Object? lastInput;

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) async {
    lastAssetPath = assetPath;
    lastInput = input;
    final isShapeModel = assetPath.contains('shape');
    final classScores = isShapeModel
        ? [0.2, 0.3, 0.5]
        : [0.05, 0.85, 0.03, 0.02, 0.01, 0.01, 0.01, 0.01, 0.005, 0.005];
    return [
      const TfliteTensorOutput(
        name: 'conv_activation',
        shape: [1, 2, 2, 2],
        data: [0, 2, 2, 4, 4, 6, 6, 8],
      ),
      TfliteTensorOutput(
        name: 'class_scores',
        shape: [1, classScores.length],
        data: classScores,
      ),
    ];
  }

  @override
  void release(String assetPath) {}

  @override
  void dispose() {}
}

void main() {
  group('DL-7 drawing preprocessing and output math', () {
    test('provides digit and shape model choices with bundled assets', () {
      expect(dl5Models, hasLength(4));
      expect(
        dl5Models.take(3).every((model) => model.task == Dl5Task.digit),
        isTrue,
      );
      expect(dl5Models.last.task, Dl5Task.shape);
      expect(dl5Models.first.classes, hasLength(10));
      expect(dl5Models.last.classes, ['Circle', 'Square', 'Triangle']);
      expect(dl5Models.map((model) => model.assetPath).toSet(), hasLength(4));
    });

    test('resizes strokes to 28x28 normalized grayscale values', () {
      final blank = preprocessDl5Strokes(const []);
      final drawn = preprocessDl5Strokes([
        const [Dl5Point(0.25, 0.5), Dl5Point(0.75, 0.5)],
      ]);
      final dot = preprocessDl5Strokes(const [
        [Dl5Point(0.5, 0.5)],
      ]);

      expect(blank, isA<Float32List>());
      expect(blank, hasLength(28 * 28));
      expect(blank.every((value) => value == 0), isTrue);
      expect(drawn, hasLength(28 * 28));
      expect(drawn.any((value) => value > 0), isTrue);
      expect(drawn.every((value) => value >= 0 && value <= 1), isTrue);
      expect(drawn.any((value) => value == 1), isTrue);
      expect(dot.any((value) => value > 0), isTrue);
    });

    test('parses feature maps and sorts the chosen model output scores', () {
      final model = dl5Models.last;
      final result = parseDl5Outputs([
        const TfliteTensorOutput(
          name: 'features',
          shape: [1, 2, 2, 2],
          data: [0, 2, 2, 4, 4, 6, 6, 8],
        ),
        const TfliteTensorOutput(
          name: 'classes',
          shape: [1, 3],
          data: [0.2, 0.3, 0.5],
        ),
      ], model);

      expect(result.featureMaps, hasLength(1));
      expect(result.featureMaps.first.spatialValues, [1, 3, 5, 7]);
      expect(result.predictions.map((prediction) => prediction.label), [
        'Triangle',
        'Square',
        'Circle',
      ]);
      expect(result.predictions.first.score, 0.5);
      expect(() => parseDl5Outputs(const [], model), throwsStateError);
      expect(
        () => parseDl5Outputs([
          const TfliteTensorOutput(
            name: 'invalid',
            shape: [1, 2],
            data: [0.2, 0.8],
          ),
        ], model),
        throwsStateError,
      );
    });
  });

  group('DL-7 curriculum and wiring', () {
    test('preserves metadata and provides complete lab content', () {
      expect(dl7Experiment.id, 37);
      expect(dl7Experiment.code, 'DL-7');
      expect(dl7Experiment.stage, StageId.dl);
      expect(dl7Experiment.slug, 'dl-7-cnn-image-classification');
      expect(dl7Experiment.simStatus, SimStatus.live);
      expect(dl7Experiment.simulationBuilder, isNotNull);
      expect(dl7Experiment.theory, hasLength(4));
      expect(dl7Experiment.procedure, hasLength(5));
      expect(dl7Experiment.preTest, hasLength(5));
      expect(dl7Experiment.postTest, hasLength(10));
      expect(dl7Experiment.references, hasLength(3));
      expect(dl7Experiment.glossary.map((term) => term.term), [
        '2D Convolution',
        'Max Pooling',
        'Channel Depth',
        'Logits / Softmax',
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

  group('DL-7 on-device classification UI', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'draws, classifies, and switches model at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });
          final service = _FakeTfliteService();

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: TfliteServiceScope(
                service: service,
                child: const Scaffold(
                  body: SingleChildScrollView(child: Dl5Simulation()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('CNN Image Classification Lab'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('dl7-drawing-canvas')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          final canvas = find.byKey(const ValueKey('dl7-drawing-canvas'));
          await tester.ensureVisible(canvas);
          final canvasRect = tester.getRect(canvas);
          await tester.dragFrom(
            canvasRect.topLeft + Offset(40, canvasRect.height / 2),
            Offset(canvasRect.width * 0.6, 0),
          );
          await tester.pumpAndSettle();
          expect(find.text('Drawing ready'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final classify = find.byKey(const ValueKey('dl7-classify'));
          await tester.ensureVisible(classify);
          await tester.tap(classify);
          await tester.pumpAndSettle();
          expect(
            service.lastAssetPath,
            'assets/models/dl7/dl7_digit_c1.tflite',
          );
          expect(service.lastInput, isA<Float32List>());
          final input = service.lastInput! as Float32List;
          expect(input, hasLength(28 * 28));
          expect(input.any((value) => value > 0), isTrue);
          expect(find.text('1'), findsWidgets);
          expect(find.byKey(const ValueKey('dl7-heatmap')), findsOneWidget);
          expect(tester.takeException(), isNull);

          final shapeModel = find.text('Shape CNN-C2');
          await tester.ensureVisible(shapeModel);
          await tester.tap(shapeModel);
          await tester.pumpAndSettle();
          expect(find.text('Triangle'), findsNothing);
          expect(tester.takeException(), isNull);

          await tester.ensureVisible(classify);
          await tester.tap(classify);
          await tester.pumpAndSettle();
          expect(
            service.lastAssetPath,
            'assets/models/dl7/dl7_shape_c2.tflite',
          );
          expect(find.text('Triangle'), findsWidgets);
          expect(tester.takeException(), isNull);

          final clear = find.byKey(const ValueKey('dl7-clear'));
          await tester.ensureVisible(clear);
          await tester.tap(clear);
          await tester.pumpAndSettle();
          expect(find.text('Triangle'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
