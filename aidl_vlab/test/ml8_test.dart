import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_8_logistic_regression.dart';
import 'package:aidl_vlab/experiments/ml/ml_8_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_8_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-8 logistic regression math parity', () {
    test('creates deterministic stratified binary data', () {
      final points = makeMl8Dataset();
      expect(points, hasLength(96));
      expect(points.where((point) => point.label == 0), hasLength(48));
      expect(points.where((point) => point.label == 1), hasLength(48));
      expect(points.first.id, 0);
      expect(points.last.id, 95);
      expect(
        points.map((point) => point.x),
        makeMl8Dataset().map((point) => point.x),
      );
      expect(makeMl8Dataset(seed: 803).first.x, isNot(points.first.x));
      final split = splitMl8Data(points);
      expect(split.train, hasLength(72));
      expect(split.test, hasLength(24));
      expect(split.train.where((point) => point.label == 0), hasLength(36));
      expect(split.train.where((point) => point.label == 1), hasLength(36));
      expect(split.test.where((point) => point.label == 0), hasLength(12));
      expect(split.test.where((point) => point.label == 1), hasLength(12));
    });

    test(
      'constructs linear and quadratic features and stable sigmoid values',
      () {
        const point = Ml8Point(id: 0, x: 2, y: -3, label: 1);
        expect(ml8Features(point, polynomial: false), [1, 2, -3]);
        expect(ml8Features(point, polynomial: true), [1, 2, -3, 4, -6, 9]);
        expect(sigmoidMl8(0), 0.5);
        expect(sigmoidMl8(100), closeTo(1, 1e-12));
        expect(sigmoidMl8(-100), closeTo(0, 1e-12));
      },
    );

    test(
      'batch training reduces cross-entropy and supports regularized features',
      () {
        final training = splitMl8Data(makeMl8Dataset()).train;
        final linear = trainMl8Logistic(
          samples: training,
          learningRate: 0.08,
          regularization: 0.08,
          polynomial: false,
        );
        expect(linear.weights, hasLength(3));
        expect(linear.losses, hasLength(91));
        expect(linear.losses.last, lessThan(linear.losses.first));
        expect(linear.weights.every((weight) => weight.isFinite), isTrue);
        expect(probabilityMl8(linear, training.first), inInclusiveRange(0, 1));

        final polynomial = trainMl8Logistic(
          samples: training,
          learningRate: 0.08,
          regularization: 0.08,
          polynomial: true,
          epochs: 25,
        );
        expect(polynomial.weights, hasLength(6));
        expect(polynomial.losses, hasLength(6));
        expect(polynomial.polynomial, isTrue);
        expect(
          () => trainMl8Logistic(
            samples: const [],
            learningRate: 0.1,
            regularization: 0,
            polynomial: false,
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'evaluates threshold decisions, confusion matrix, and empty guards',
      () {
        const model = Ml8Model(
          weights: [0, 0, 0],
          losses: [],
          polynomial: false,
        );
        const testing = [
          Ml8Point(id: 0, x: 0, y: 0, label: 0),
          Ml8Point(id: 1, x: 1, y: 0, label: 1),
          Ml8Point(id: 2, x: 0, y: 1, label: 0),
          Ml8Point(id: 3, x: 1, y: 1, label: 1),
        ];
        final lowThreshold = evaluateMl8Model(
          model: model,
          testing: testing,
          threshold: 0.5,
        );
        expect(
          [
            lowThreshold.confusion.trueNegative,
            lowThreshold.confusion.falsePositive,
            lowThreshold.confusion.falseNegative,
            lowThreshold.confusion.truePositive,
          ],
          [0, 2, 0, 2],
        );
        expect(lowThreshold.accuracy, 0.5);
        expect(lowThreshold.precision, 0.5);
        expect(lowThreshold.recall, 1);

        final highThreshold = evaluateMl8Model(
          model: model,
          testing: testing,
          threshold: 0.51,
        );
        expect(
          [
            highThreshold.confusion.trueNegative,
            highThreshold.confusion.falsePositive,
            highThreshold.confusion.falseNegative,
            highThreshold.confusion.truePositive,
          ],
          [2, 0, 2, 0],
        );
        expect(highThreshold.precision, 0);
        expect(highThreshold.recall, 0);
        expect(
          evaluateMl8Model(
            model: model,
            testing: const [],
            threshold: 0.5,
          ).accuracy,
          0,
        );
      },
    );

    test('calculates heatmap boundaries and maps canvas taps to features', () {
      const model = Ml8Model(
        weights: [0, 1, -1],
        losses: [],
        polynomial: false,
      );
      final surface = calculateMl8DecisionSurface(
        model: model,
        threshold: 0.5,
        columns: 8,
        rows: 6,
      );
      expect(surface.cells, hasLength(48));
      expect(surface.boundaries, isNotEmpty);
      expect(surface.cells.map((cell) => cell.label).toSet(), {0, 1});
      expect(
        () => calculateMl8DecisionSurface(
          model: model,
          threshold: 0.5,
          columns: 0,
        ),
        throwsArgumentError,
      );

      final point = mapMl8Tap(
        dx: 290,
        dy: 187,
        width: 560,
        height: 390,
        id: 10000,
        label: 1,
      );
      expect(point.id, 10000);
      expect(point.label, 1);
      expect(point.x, closeTo(0, 1e-12));
      expect(point.y, closeTo(0, 1e-12));
      expect(
        () => mapMl8Tap(dx: 1, dy: 1, width: 0, height: 10, id: 0, label: 0),
        throwsArgumentError,
      );
      expect(formatMl8Percent(0.625), '62.5%');
    });
  });

  group('ML-8 experiment curriculum and wiring', () {
    test(
      'has live logistic-regression simulation and complete lab content',
      () {
        expect(ml8Experiment.id, 29);
        expect(ml8Experiment.code, 'ML-8');
        expect(ml8Experiment.stage, StageId.ml);
        expect(ml8Experiment.slug, 'ml-8-logistic-regression');
        expect(ml8Experiment.title, 'Logistic Regression');
        expect(ml8Experiment.simStatus, SimStatus.live);
        expect(ml8Experiment.simulationBuilder, isNotNull);
        expect(ml8Experiment.theory, hasLength(4));
        expect(ml8Experiment.procedure, hasLength(5));
        expect(ml8Experiment.preTest, hasLength(5));
        expect(ml8Experiment.postTest, hasLength(10));
        expect(ml8Experiment.references, hasLength(3));
        expect(ml8Experiment.glossary.map((term) => term.term), [
          'Log-Odds (Logit)',
          'Binary Cross-Entropy',
          'Lazy Learner',
          'Feature Scaling',
        ]);
        for (final question in [
          ...ml8Experiment.preTest,
          ...ml8Experiment.postTest,
        ]) {
          expect(question.options, hasLength(4));
          expect(question.answer, inInclusiveRange(0, 3));
          expect(question.explanation, isNotEmpty);
        }
      },
    );
  });

  group('ML-8 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to logistic controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml8Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Logistic Regression'), findsOneWidget);
          expect(find.text('Probability heatmap'), findsOneWidget);
          expect(find.text('Training loss'), findsOneWidget);
          expect(find.text('Added samples: 0'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final polynomialSwitch = find.byType(Switch).first;
          await tester.ensureVisible(polynomialSwitch);
          await tester.tap(polynomialSwitch);
          await tester.pumpAndSettle();
          expect(find.text('Learned weights · 6 features'), findsOneWidget);
          expect(find.text('x1²'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final thresholdSlider = find.descendant(
            of: find.byType(SimSlider).at(2),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(thresholdSlider);
          await tester.drag(thresholdSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('0.90'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final classOne = find.text('Class 1').first;
          await tester.ensureVisible(classOne);
          await tester.tap(classOne);
          await tester.pumpAndSettle();
          final heatmap = find.byType(SimPanel).first;
          await tester.ensureVisible(heatmap);
          await tester.tapAt(tester.getRect(heatmap).center);
          await tester.pumpAndSettle();
          expect(find.text('Added samples: 1'), findsOneWidget);
          expect(find.textContaining('73 training samples'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final clear = find.text('Clear added points');
          await tester.ensureVisible(clear);
          await tester.tap(clear);
          await tester.pumpAndSettle();
          expect(find.text('Added samples: 0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
