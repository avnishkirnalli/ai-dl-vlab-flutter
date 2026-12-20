import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_1_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_1_optimizers_and_learning_rate_comparison.dart';
import 'package:aidl_vlab/experiments/dl/dl_1_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DL-1 optimizer math parity', () {
    test('loss and gradient match the website objective', () {
      expect(dl1Loss(-3.5, 3.2), closeTo(20.33869889819915, 1e-12));
      final gradient = dl1Gradient(-3.5, 3.2);
      expect(gradient.x, closeTo(-5.320296556184422, 1e-12));
      expect(gradient.y, closeTo(2.538377103762745, 1e-12));
      expect(dl1Loss(2, -1), closeTo(0.037783, 1e-5));
    });

    test('each optimizer uses its website update rule', () {
      final expected = <Dl1Optimizer, Dl1Point>{
        Dl1Optimizer.sgd: const Dl1Point(
          x: -3.074376275505246,
          y: 2.9969298316989805,
          loss: 17.68269661946416,
        ),
        Dl1Optimizer.momentum: const Dl1Point(
          x: -3.074376275505246,
          y: 2.9969298316989805,
          loss: 17.68269661946416,
        ),
        Dl1Optimizer.rmsProp: const Dl1Point(
          x: -3.247017788690205,
          y: 2.94701779033815,
          loss: 18.416045495119665,
        ),
        Dl1Optimizer.adam: const Dl1Point(
          x: -3.4200000001503676,
          y: 3.1200000003151622,
          loss: 19.717160960093608,
        ),
      };

      for (final entry in expected.entries) {
        final points = trainDl1(
          optimizer: entry.key,
          learningRate: 0.08,
          epochs: 1,
        );
        expect(points, hasLength(2));
        expect(points.first.x, -3.5);
        expect(points.first.y, 3.2);
        expect(points.last.x, closeTo(entry.value.x, 1e-10));
        expect(points.last.y, closeTo(entry.value.y, 1e-10));
        expect(points.last.loss, closeTo(entry.value.loss, 1e-10));
      }

      final momentumAfterTwoSteps = trainDl1(
        optimizer: Dl1Optimizer.momentum,
        learningRate: 0.08,
        epochs: 2,
      ).last;
      expect(momentumAfterTwoSteps.x, closeTo(-2.3036007705002297, 1e-10));
      expect(momentumAfterTwoSteps.y, closeTo(2.621579858613546, 1e-10));
      expect(momentumAfterTwoSteps.loss, closeTo(13.255650043258491, 1e-10));
    });

    test('zero steps and zero learning rate preserve the start; updates are clamped', () {
      final zeroSteps = trainDl1(
        optimizer: Dl1Optimizer.adam,
        learningRate: 0.08,
        epochs: 0,
      );
      expect(zeroSteps, hasLength(1));
      expect(zeroSteps.single.x, -3.5);
      expect(zeroSteps.single.y, 3.2);

      final zeroRate = trainDl1(
        optimizer: Dl1Optimizer.sgd,
        learningRate: 0,
        epochs: 4,
      );
      expect(zeroRate, hasLength(5));
      expect(zeroRate.last.x, -3.5);
      expect(zeroRate.last.y, 3.2);

      final clamped = trainDl1(
        optimizer: Dl1Optimizer.sgd,
        learningRate: 1000,
        epochs: 1,
      ).last;
      expect(clamped.x, inInclusiveRange(-5, 5));
      expect(clamped.y, inInclusiveRange(-5, 5));
      expect(
        () => trainDl1(
          optimizer: Dl1Optimizer.adam,
          learningRate: double.infinity,
          epochs: 1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('DL-1 curriculum and wiring', () {
    test('preserves metadata and provides the complete lab content', () {
      expect(dl1Experiment.id, 33);
      expect(dl1Experiment.code, 'DL-1');
      expect(dl1Experiment.stage, StageId.dl);
      expect(
        dl1Experiment.slug,
        'dl-1-optimizers-and-learning-rate-comparison',
      );
      expect(dl1Experiment.simStatus, SimStatus.live);
      expect(dl1Experiment.simulationBuilder, isNotNull);
      expect(dl1Experiment.theory, hasLength(4));
      expect(dl1Experiment.procedure, hasLength(5));
      expect(dl1Experiment.preTest, hasLength(5));
      expect(dl1Experiment.postTest, hasLength(10));
      expect(dl1Experiment.references, hasLength(3));
      expect(dl1Experiment.glossary.map((term) => term.term), [
        'SGD',
        'RMSProp',
        'Momentum',
        'Non-Convex Surface',
      ]);

      for (final question in [
        ...dl1Experiment.preTest,
        ...dl1Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('DL-1 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to optimizer controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Dl1Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Optimization path'), findsOneWidget);
          expect(find.text('Optimizer comparison'), findsOneWidget);
          expect(find.text('Current loss'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final sgd = find.text('SGD').first;
          await tester.ensureVisible(sgd);
          await tester.tap(sgd);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final learningRateSlider = find.descendant(
            of: find.byType(SimSlider).first,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(learningRateSlider);
          await tester.drag(learningRateSlider, const Offset(36, 0));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final stepButton = find.text('Step');
          await tester.ensureVisible(stepButton);
          await tester.tap(stepButton);
          await tester.pumpAndSettle();
          expect(find.text('1 / 100'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final resetButton = find.text('Reset');
          await tester.ensureVisible(resetButton);
          await tester.tap(resetButton);
          await tester.pumpAndSettle();
          expect(find.text('0 / 100'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final runButton = find.text('Run');
          await tester.ensureVisible(runButton);
          await tester.tap(runButton);
          await tester.pump(const Duration(milliseconds: 60));
          expect(find.text('Pause'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final pauseButton = find.text('Pause');
          await tester.ensureVisible(pauseButton);
          await tester.tap(pauseButton);
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
