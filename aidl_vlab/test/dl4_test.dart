import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_2_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_4_overfitting_and_regularization.dart';
import 'package:aidl_vlab/experiments/dl/dl_2_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DL-4 polynomial and regularization math', () {
    test('seeded sine data has reproducible 50/20 partitions', () {
      final first = createDl2Dataset();
      final second = createDl2Dataset();
      final alternate = createDl2Dataset(seed: 123);

      expect(first.train, hasLength(50));
      expect(first.validation, hasLength(20));
      expect(
        first.train.map((point) => (point.x, point.y)),
        second.train.map((point) => (point.x, point.y)),
      );
      expect(
        first.validation.map((point) => (point.x, point.y)),
        second.validation.map((point) => (point.x, point.y)),
      );
      expect(first.train.first.y, isNot(alternate.train.first.y));
      for (final point in [...first.train, ...first.validation]) {
        expect(point.x, inInclusiveRange(-1, 1));
        expect(point.y, inInclusiveRange(-1, 1));
      }
    });

    test('prediction and L1/L2 loss exclude the intercept from penalties', () {
      const points = [Dl2Point(0, 0)];
      expect(dl2Predict([1, 2], 0.5), 2);
      expect(
        dl2CalculateLoss(
          weights: [0, 2],
          points: points,
          regularization: Dl2Regularization.none,
          lambda: 0.1,
        ),
        0,
      );
      expect(
        dl2CalculateLoss(
          weights: [0, 2],
          points: points,
          regularization: Dl2Regularization.l1,
          lambda: 0.1,
        ),
        closeTo(0.2, 1e-12),
      );
      expect(
        dl2CalculateLoss(
          weights: [0, 2],
          points: points,
          regularization: Dl2Regularization.l2,
          lambda: 0.1,
        ),
        closeTo(0.4, 1e-12),
      );
      expect(
        dl2CalculateLoss(
          weights: [2],
          points: const [Dl2Point(0, 0)],
          regularization: Dl2Regularization.l2,
          lambda: 10,
        ),
        4,
      );
    });

    test('gradient descent snapshots include initial and final epochs', () {
      const dataset = Dl2Dataset(
        train: [Dl2Point(0, 1)],
        validation: [Dl2Point(0, 1)],
      );
      final shortRun = trainDl2Model(
        degree: 0,
        regularization: Dl2Regularization.none,
        lambda: 0,
        dataset: dataset,
        totalEpochs: 1,
      );
      expect(shortRun, hasLength(2));
      expect(shortRun.first.epoch, 0);
      expect(shortRun.first.trainLoss, 1);
      expect(shortRun.last.epoch, 1);
      expect(shortRun.last.weights.single, closeTo(0.05, 1e-12));
      expect(shortRun.last.trainLoss, closeTo(0.9025, 1e-12));

      final fullRun = trainDl2Model(
        degree: 3,
        regularization: Dl2Regularization.l2,
        lambda: 0.01,
        dataset: createDl2Dataset(),
      );
      expect(fullRun, hasLength(151));
      expect(fullRun.first.epoch, 0);
      expect(fullRun.last.epoch, 300);
      expect(fullRun.first.weights, [0, 0.01, 0.01, 0.01]);
      expect(
        () => dl2CalculateLoss(
          weights: [0],
          points: const [],
          regularization: Dl2Regularization.none,
          lambda: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('DL-4 curriculum and wiring', () {
    test('preserves metadata and provides the complete lab content', () {
      expect(dl4Experiment.id, 34);
      expect(dl4Experiment.code, 'DL-2');
      expect(dl4Experiment.stage, StageId.dl);
      expect(dl4Experiment.slug, 'dl-4-overfitting-and-regularization');
      expect(dl4Experiment.simStatus, SimStatus.live);
      expect(dl4Experiment.simulationBuilder, isNotNull);
      expect(dl4Experiment.theory, hasLength(4));
      expect(dl4Experiment.procedure, hasLength(5));
      expect(dl4Experiment.preTest, hasLength(5));
      expect(dl4Experiment.postTest, hasLength(10));
      expect(dl4Experiment.references, hasLength(3));
      expect(dl4Experiment.glossary.map((term) => term.term), [
        'Overfitting',
        'Underfitting',
        'L1 / L2 Regularization',
        'Bias-Variance Trade-off',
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

  group('DL-4 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to regularization controls at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(child: Dl2Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Model Fit'), findsOneWidget);
          expect(find.text('Training progress'), findsNWidgets(2));
          expect(find.text('Possible underfitting'), findsNothing);
          expect(tester.takeException(), isNull);

          final l1 = find.text('L1').first;
          await tester.ensureVisible(l1);
          await tester.tap(l1);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final lambdaSlider = find.descendant(
            of: find.byType(SimSlider).last,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(lambdaSlider);
          await tester.drag(lambdaSlider, const Offset(30, 0));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final runButton = find.text('Run Training');
          await tester.ensureVisible(runButton);
          await tester.tap(runButton);
          await tester.pump();
          expect(find.text('Pause'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final pauseButton = find.text('Pause');
          await tester.ensureVisible(pauseButton);
          await tester.tap(pauseButton);
          await tester.pump();
          expect(tester.takeException(), isNull);

          final nextStep = find.text('Next Step');
          await tester.ensureVisible(nextStep);
          await tester.tap(nextStep);
          await tester.pumpAndSettle();
          expect(find.text('Epoch 2 / 300'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final resetButton = find.text('Reset');
          await tester.ensureVisible(resetButton);
          await tester.tap(resetButton);
          await tester.pumpAndSettle();
          expect(find.text('Epoch 0 / 300'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
