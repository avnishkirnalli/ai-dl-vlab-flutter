import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_5_cnn_feature_map_visualization.dart';
import 'package:aidl_vlab/experiments/dl/dl_3_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_3_sim.dart';
import 'package:aidl_vlab/services/tflite_service.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTfliteService implements TfliteService {
  String? lastAssetPath;
  List<double>? lastInput;

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) async {
    lastAssetPath = assetPath;
    lastInput = (input as List).cast<double>();
    final latentSize = assetPath.contains('_b32_')
        ? 32
        : assetPath.contains('_b8_')
        ? 8
        : 2;
    return [
      TfliteTensorOutput(
        name: 'reconstruction',
        shape: const [1, 784],
        data: List<double>.filled(784, 0.4),
      ),
      TfliteTensorOutput(
        name: 'latent',
        shape: [1, latentSize],
        data: List<double>.generate(latentSize, (index) => index / 10),
      ),
      const TfliteTensorOutput(name: 'error', shape: [1, 1], data: [0.09]),
    ];
  }

  @override
  void release(String assetPath) {}

  @override
  void dispose() {}
}

void main() {
  group('DL-5 input and inference math', () {
    test('flattens the 28x28 input in row-major order and clips pixels', () {
      final pixels = List<List<double>>.generate(
        28,
        (row) => List<double>.generate(
          28,
          (column) => row == 0 && column == 0
              ? -0.5
              : row == 0 && column == 1
              ? 1.5
              : (row * 28 + column) / 784,
        ),
      );
      final flat = flattenDl3Pixels(pixels);

      expect(flat, hasLength(784));
      expect(flat[0], 0);
      expect(flat[1], 1);
      expect(flat[28], closeTo(28 / 784, 1e-12));
      expect(flat.every((value) => value >= 0 && value <= 1), isTrue);
      expect(
        () => flattenDl3Pixels(const [
          [0, 1],
        ]),
        throwsArgumentError,
      );
      expect(
        () => flattenDl3Pixels(
          List<List<double>>.generate(
            28,
            (index) => List<double>.filled(28, index == 0 ? double.nan : 0),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('model presets and output shapes match all nine bundled variants', () {
      expect(dl3ModelChoices, hasLength(9));
      expect(dl3ModelChoices.map((choice) => choice.latentSize).toSet(), {
        2,
        8,
        32,
      });
      expect(
        dl3ModelChoices.map((choice) => choice.assetPath).toSet(),
        hasLength(9),
      );

      final result = parseDl3Outputs([
        TfliteTensorOutput(
          name: 'reconstruction',
          shape: const [1, 784],
          data: List<double>.filled(784, 0.5),
        ),
        const TfliteTensorOutput(
          name: 'latent',
          shape: [1, 8],
          data: [0, 1, 2, 3, 4, 5, 6, 7],
        ),
        const TfliteTensorOutput(name: 'mse', shape: [1, 1], data: [0.05]),
      ], latentSize: 8);
      expect(result.reconstruction, hasLength(784));
      expect(result.latent, [0, 1, 2, 3, 4, 5, 6, 7]);
      expect(result.error, 0.05);
      expect(dl3IsAnomaly(0.05, 0.05), isFalse);
      expect(dl3IsAnomaly(0.050001, 0.05), isTrue);

      expect(() => parseDl3Outputs(const [], latentSize: 8), throwsStateError);
      expect(
        () => parseDl3Outputs([
          TfliteTensorOutput(
            name: 'reconstruction-a',
            shape: const [1, 784],
            data: List<double>.filled(784, 0),
          ),
          TfliteTensorOutput(
            name: 'reconstruction-b',
            shape: const [1, 784],
            data: List<double>.filled(784, 0),
          ),
        ], latentSize: 8),
        throwsStateError,
      );
    });

    test('bundled demo samples are valid 28x28 inputs', () async {
      final samples = await loadDl3Samples();
      expect(samples, hasLength(14));
      expect(samples.first.id, 'digit_0');
      expect(samples.where((sample) => sample.kind == 'unusual'), hasLength(4));
      expect(
        samples.every(
          (sample) => flattenDl3Pixels(sample.pixels).length == 784,
        ),
        isTrue,
      );
      expect(samples.last.displayName, 'Unusual · unusual_bag');
    });
  });

  group('DL-5 curriculum and wiring', () {
    test('preserves metadata and provides the complete lab content', () {
      expect(dl5Experiment.id, 35);
      expect(dl5Experiment.code, 'DL-3');
      expect(dl5Experiment.stage, StageId.dl);
      expect(dl5Experiment.slug, 'dl-5-cnn-feature-map-visualization');
      expect(dl5Experiment.simStatus, SimStatus.live);
      expect(dl5Experiment.simulationBuilder, isNotNull);
      expect(dl5Experiment.theory, hasLength(4));
      expect(dl5Experiment.procedure, hasLength(5));
      expect(dl5Experiment.preTest, hasLength(5));
      expect(dl5Experiment.postTest, hasLength(10));
      expect(dl5Experiment.references, hasLength(3));
      expect(dl5Experiment.glossary.map((term) => term.term), [
        'Encoder / Decoder',
        'Bottleneck',
        'Denoising Autoencoder',
        'Reconstruction Error',
      ]);

      for (final question in [
        ...dl5Experiment.preTest,
        ...dl5Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('DL-5 autoencoder inference UI', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'runs a selected model without mobile overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final samples = await tester.runAsync(loadDl3Samples);
          expect(samples, isNotNull);
          final service = _FakeTfliteService();

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: TfliteServiceScope(
                service: service,
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: Dl3Simulation(samples: samples),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.text('Autoencoder Explorer'), findsOneWidget);
          expect(find.text('Original input'), findsOneWidget);
          expect(find.text('Latent representation'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final sampleDropdown = find.byType(DropdownButton<String>);
          await tester.ensureVisible(sampleDropdown);
          await tester.tap(sampleDropdown);
          await tester.pumpAndSettle();
          await tester.drag(
            find.byType(Scrollable).last,
            const Offset(0, -400),
          );
          await tester.pumpAndSettle();
          final unusualSample = find.text('Unusual · unusual_tshirt').last;
          await tester.tap(unusualSample);
          await tester.pumpAndSettle();
          expect(find.text('Unusual · unusual_tshirt'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final reluOptions = find.text('ReLU');
          await tester.ensureVisible(reluOptions.at(1));
          await tester.tap(reluOptions.at(1));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final runButton = find.byKey(const ValueKey('dl5-run'));
          await tester.ensureVisible(runButton);
          await tester.tap(runButton);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(
            service.lastAssetPath,
            'assets/models/dl5/dl5_ae_b8_relu.tflite',
          );
          expect(service.lastInput, hasLength(784));
          expect(find.text('0.090000'), findsOneWidget);
          expect(find.text('Unusual reconstruction error'), findsOneWidget);
          expect(find.text('8-dimensional compressed vector'), findsOneWidget);
          expect(find.text('Reconstructed output'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
