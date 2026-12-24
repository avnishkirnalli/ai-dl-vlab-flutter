import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_8_inception_resnet_feature_visualization.dart';
import 'package:aidl_vlab/experiments/dl/dl_6_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DL-8 precomputed data', () {
    test(
      'bundled dataset contains all sample, layer, and prediction data',
      () async {
        final dataset = await loadDl6Dataset();

        expect(dataset.precomputed, isTrue);
        expect(dataset.randomWeights, isFalse);
        expect(dataset.model, contains('Inception-ResNet-v2'));
        expect(dataset.layers, hasLength(3));
        expect(dataset.samples, hasLength(12));
        expect(dataset.samples.first.id, 'img01');
        expect(dataset.samples.first.top5, hasLength(5));
        expect(
          dataset.samples.first.featureMaps[Dl6Depth.early]!.channels,
          hasLength(16),
        );
        expect(dataset.layers.map((layer) => layer.shape.last), [
          192,
          1088,
          2080,
        ]);
      },
    );
  });

  group('DL-8 curriculum and wiring', () {
    test('preserves metadata and provides the complete lab content', () {
      expect(dl8Experiment.id, 38);
      expect(dl8Experiment.code, 'DL-8');
      expect(dl8Experiment.stage, StageId.dl);
      expect(dl8Experiment.slug, 'dl-8-inception-resnet-feature-visualization');
      expect(dl8Experiment.simStatus, SimStatus.precomputed);
      expect(dl8Experiment.simulationBuilder, isNotNull);
      expect(dl8Experiment.theory, hasLength(4));
      expect(dl8Experiment.procedure, hasLength(5));
      expect(dl8Experiment.preTest, hasLength(5));
      expect(dl8Experiment.postTest, hasLength(10));
      expect(dl8Experiment.references, hasLength(3));
      expect(dl8Experiment.glossary.map((term) => term.term), [
        'Inception Module',
        'Residual Skip',
        'Channel Montage',
        'Precomputed Demonstration',
      ]);

      for (final question in [
        ...dl8Experiment.preTest,
        ...dl8Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('DL-8 precomputed mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'loads assets and responds to sample/depth controls at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final dataset = await tester.runAsync(loadDl6Dataset);
          expect(dataset, isNotNull);
          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Dl6Simulation(dataset: dataset),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(
            find.text('Inception-ResNet Feature Map Explorer'),
            findsOneWidget,
          );
          expect(find.text('Precomputed model results'), findsOneWidget);
          expect(find.text('school bus'), findsOneWidget);
          expect(find.text('activation_4'), findsWidgets);
          expect(
            find.textContaining('Unable to load bundled image'),
            findsNothing,
          );
          expect(tester.takeException(), isNull);

          final sampleTwo = find.text('Sample 02');
          await tester.ensureVisible(sampleTwo);
          await tester.tap(sampleTwo);
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('02.jpg'), findsOneWidget);
          expect(find.text('acoustic guitar'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final middle = find.text('Middle layers');
          await tester.ensureVisible(middle);
          await tester.tap(middle);
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('block17_10_ac'), findsWidgets);
          expect(find.text('17 × 17 × 1088'), findsWidgets);
          expect(tester.takeException(), isNull);

          final late = find.text('Late layers');
          await tester.ensureVisible(late);
          await tester.tap(late);
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('block8_5_ac'), findsWidgets);
          expect(find.text('8 × 8 × 2080'), findsWidgets);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
