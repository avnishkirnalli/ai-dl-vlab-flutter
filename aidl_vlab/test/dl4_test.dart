import 'dart:typed_data';

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_4_cnn_feature_map_visualization_mobilenetv2.dart';
import 'package:aidl_vlab/experiments/dl/dl_4_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_4_sim.dart';
import 'package:aidl_vlab/services/tflite_service.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

class _FakeTfliteService implements TfliteService {
  String? lastAssetPath;
  Object? lastInput;

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) async {
    lastAssetPath = assetPath;
    lastInput = input;
    final scores = List<double>.filled(1000, 0);
    scores[2] = 0.95;
    scores[1] = 0.8;
    scores[7] = 0.7;
    scores[4] = 0.6;
    scores[9] = 0.5;
    return [
      const TfliteTensorOutput(
        name: 'early_feature',
        shape: [1, 2, 2, 2],
        data: [0, 2, 2, 4, 4, 6, 6, 8],
      ),
      const TfliteTensorOutput(
        name: 'late_feature',
        shape: [1, 1, 1, 2],
        data: [2, 6],
      ),
      TfliteTensorOutput(
        name: 'class_scores',
        shape: const [1, 1000],
        data: scores,
      ),
    ];
  }

  @override
  void release(String assetPath) {}

  @override
  void dispose() {}
}

void main() {
  group('DL-4 image preprocessing and outputs', () {
    test('center-crops to 224 RGB and preserves the 0–255 float range', () {
      final image = img.Image(width: 3, height: 1);
      image.setPixelRgb(0, 0, 255, 0, 0);
      image.setPixelRgb(1, 0, 0, 255, 0);
      image.setPixelRgb(2, 0, 0, 0, 255);

      final input = preprocessDl4Image(
        Uint8List.fromList(img.encodePng(image)),
      );

      expect(input, hasLength(224 * 224 * 3));
      expect(input[0], closeTo(0, 1e-5));
      expect(input[1], closeTo(255, 1e-5));
      expect(input[2], closeTo(0, 1e-5));
      expect(input.every((value) => value >= 0 && value <= 255), isTrue);
    });

    test('summarizes feature maps and ranks the five highest class scores', () {
      final labels = List<String>.generate(1000, (index) => 'class-$index');
      final scores = List<double>.filled(1000, 0);
      scores[2] = 0.95;
      scores[1] = 0.8;
      scores[7] = 0.7;
      scores[4] = 0.6;
      scores[9] = 0.5;
      final tensors = [
        const TfliteTensorOutput(
          name: 'early',
          shape: [1, 2, 2, 2],
          data: [0, 2, 2, 4, 4, 6, 6, 8],
        ),
        const TfliteTensorOutput(
          name: 'late',
          shape: [1, 1, 1, 2],
          data: [2, 6],
        ),
        TfliteTensorOutput(
          name: 'scores',
          shape: const [1, 1000],
          data: scores,
        ),
      ];

      final result = parseDl4Outputs(tensors, labels);

      expect(result.featureMaps, hasLength(2));
      expect(result.featureMaps.first.spatialValues, [1, 3, 5, 7]);
      expect(result.featureMaps.first.mean, 4);
      expect(result.featureMaps.first.max, 8);
      expect(result.predictions.map((item) => item.index), [2, 1, 7, 4, 9]);
      expect(result.predictions.first.label, 'class-2');
      expect(result.predictions.first.score, 0.95);
      expect(() => parseDl4Outputs(const [], labels), throwsStateError);
      expect(
        () => parseDl4Outputs(const [], const ['too few']),
        throwsArgumentError,
      );
    });

    test('bundled labels and all sample paths are available', () async {
      final labels = await loadDl4Labels();
      expect(labels, hasLength(1000));
      expect(labels[0], 'tench');
      expect(labels[2], 'great_white_shark');
      expect(dl4SampleAsset(0), 'assets/data/dl6/dl6_samples/01.jpg');
      expect(dl4SampleAsset(19), 'assets/data/dl6/dl6_samples/20.jpg');
      expect(() => dl4SampleAsset(20), throwsRangeError);
    });
  });

  group('DL-4 curriculum and wiring', () {
    test('preserves metadata and provides complete lab content', () {
      expect(dl4Experiment.id, 36);
      expect(dl4Experiment.code, 'DL-4');
      expect(dl4Experiment.stage, StageId.dl);
      expect(
        dl4Experiment.slug,
        'dl-4-cnn-feature-map-visualization-mobilenetv2',
      );
      expect(dl4Experiment.simStatus, SimStatus.live);
      expect(dl4Experiment.simulationBuilder, isNotNull);
      expect(dl4Experiment.theory, hasLength(4));
      expect(dl4Experiment.procedure, hasLength(5));
      expect(dl4Experiment.preTest, hasLength(5));
      expect(dl4Experiment.postTest, hasLength(10));
      expect(dl4Experiment.references, hasLength(3));
      expect(dl4Experiment.glossary.map((term) => term.term), [
        'MobileNetV2',
        'Feature Map',
        'Depthwise Separable Conv',
        'Receptive Field',
      ]);

      for (final question in [
        ...dl4Experiment.preTest,
        ...dl4Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('DL-4 on-device inference UI', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'runs MobileNetV2 and responds to controls at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final service = _FakeTfliteService();
          final labels = List<String>.generate(1000, (index) => 'class-$index');
          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: TfliteServiceScope(
                service: service,
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Dl4Simulation(labels: labels),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.text('CNN Feature Map Visualizer'), findsOneWidget);
          expect(find.text('Model preprocessing'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final sampleDropdown = find.byKey(
            const ValueKey('dl4-sample-select'),
          );
          await tester.ensureVisible(sampleDropdown);
          await tester.tap(sampleDropdown);
          await tester.pumpAndSettle();
          final secondSample = find.text('Sample 02').last;
          await tester.tap(secondSample);
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('dl4-preview-1')), findsOneWidget);
          expect(tester.takeException(), isNull);

          final runButton = find.byKey(const ValueKey('dl4-run'));
          await tester.ensureVisible(runButton);
          await tester.tap(runButton);
          await tester.pumpAndSettle();

          expect(service.lastAssetPath, dl4ModelPath);
          expect(service.lastInput, isA<Float32List>());
          final input = service.lastInput! as Float32List;
          expect(input, hasLength(224 * 224 * 3));
          expect(input.every((value) => value >= 0 && value <= 255), isTrue);
          expect(find.text('class-2'), findsOneWidget);
          expect(find.byKey(const ValueKey('dl4-heatmap')), findsOneWidget);
          expect(tester.takeException(), isNull);

          final secondMap = find.byKey(const ValueKey('dl4-feature-1'));
          await tester.ensureVisible(secondMap);
          await tester.tap(secondMap);
          await tester.pumpAndSettle();
          expect(find.text('Feature map 2'), findsOneWidget);
          expect(find.text('1 × 1 × 1 × 2'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
