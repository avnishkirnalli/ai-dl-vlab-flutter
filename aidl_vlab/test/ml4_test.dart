import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_4_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_4_model_evaluation_and_cross_validation.dart';
import 'package:aidl_vlab/experiments/ml/ml_4_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-4 model evaluation math parity', () {
    test('generates reproducible data with adjustable class balance', () {
      final samples = makeMl4Data();
      expect(samples, hasLength(80));
      expect(samples.take(48).every((sample) => sample.label == 0), isTrue);
      expect(samples.skip(48).every((sample) => sample.label == 1), isTrue);
      expect(samples.map((sample) => sample.x), makeMl4Data().map((s) => s.x));
      expect(samples.map((sample) => sample.y), makeMl4Data().map((s) => s.y));
      expect(makeMl4Data(seed: 7105).first.x, isNot(samples.first.x));
      expect(
        makeMl4Data(random: () => 0.5).map((sample) => sample.y),
        makeMl4Data(random: () => 0.5).map((sample) => sample.y),
      );

      final imbalanced = makeMl4Data(positivePercent: 70);
      expect(imbalanced.where((sample) => sample.label == 1), hasLength(56));
      expect(imbalanced.where((sample) => sample.label == 0), hasLength(24));
      expect(imbalanced.last.id, 79);
    });

    test(
      'stratifies hold-out splits and distributes each class across folds',
      () {
        final samples = makeMl4Data();
        final split = splitMl4Data(samples, 75);
        expect(split.train, hasLength(60));
        expect(split.test, hasLength(20));
        expect(split.train.where((sample) => sample.label == 0), hasLength(36));
        expect(split.train.where((sample) => sample.label == 1), hasLength(24));
        expect(split.test.where((sample) => sample.label == 0), hasLength(12));
        expect(split.test.where((sample) => sample.label == 1), hasLength(8));
        expect(
          splitMl4Data(samples, 75).test.map((sample) => sample.id),
          split.test.map((sample) => sample.id),
        );

        final folds = makeMl4Folds(samples, 5);
        expect(folds, hasLength(5));
        expect(folds.map((fold) => fold.length), [17, 17, 16, 15, 15]);
        expect(
          folds.map((fold) => fold.where((sample) => sample.label == 0).length),
          [10, 10, 10, 9, 9],
        );
        expect(
          folds.map((fold) => fold.where((sample) => sample.label == 1).length),
          [7, 7, 6, 6, 6],
        );
        expect(
          folds.expand((fold) => fold.map((sample) => sample.id)).toSet(),
          hasLength(80),
        );
        expect(
          makeMl4Folds(
            samples,
            5,
          ).map((fold) => fold.map((sample) => sample.id).toList()),
          folds.map((fold) => fold.map((sample) => sample.id).toList()),
        );
        expect(() => makeMl4Folds(samples, 0), throwsArgumentError);
      },
    );

    test('scores with five nearest neighbors and preserves distance ties', () {
      const training = [
        Ml4Sample(id: 0, x: 0, y: 0, label: 0),
        Ml4Sample(id: 1, x: 1, y: 0, label: 1),
        Ml4Sample(id: 2, x: 0, y: 1, label: 1),
        Ml4Sample(id: 3, x: 1, y: 1, label: 0),
        Ml4Sample(id: 4, x: 3, y: 3, label: 1),
        Ml4Sample(id: 5, x: 4, y: 4, label: 1),
      ];
      const query = Ml4Sample(id: 10, x: 0, y: 0, label: 0);
      expect(probabilityOfMl4ClassOne(training, query), 0.6);
      expect(probabilityOfMl4ClassOne(const [], query), 0.5);
      expect(probabilityOfMl4ClassOne(training.take(2).toList(), query), 0.5);
      final scored = scoreMl4Samples(training, const [query]).single;
      expect([scored.id, scored.label, scored.score], [10, 0, 0.6]);
    });

    test('calculates confusion counts, safe metrics, and ROC endpoints', () {
      const scores = [
        Ml4ScoredSample(id: 0, label: 1, score: 0.8),
        Ml4ScoredSample(id: 1, label: 1, score: 0.4),
        Ml4ScoredSample(id: 2, label: 0, score: 0.7),
        Ml4ScoredSample(id: 3, label: 0, score: 0.2),
      ];
      final rates = calculateMl4Rates(scores, 0.5);
      expect([rates.tn, rates.fp, rates.fn, rates.tp], [1, 1, 1, 1]);
      expect(rates.accuracy, 0.5);
      expect(rates.precision, 0.5);
      expect(rates.recall, 0.5);
      expect(rates.f1, 0.5);
      expect(rates.falsePositiveRate, 0.5);
      expect(rates.truePositiveRate, rates.recall);

      final strict = calculateMl4Rates(scores, 0.9);
      expect([strict.tn, strict.fp, strict.fn, strict.tp], [2, 0, 2, 0]);
      expect(strict.precision, 0);
      expect(strict.recall, 0);
      expect(strict.f1, 0);
      expect(calculateMl4Rates(const [], 0.5).accuracy, 0);
      expect(confusionForMl4(scores, 0.5).tp, 1);

      final roc = calculateMl4RocPoints(scores);
      expect(roc.first.threshold, double.infinity);
      expect([roc.first.falsePositiveRate, roc.first.truePositiveRate], [0, 0]);
      expect(roc.last.threshold, double.negativeInfinity);
      expect([roc.last.falsePositiveRate, roc.last.truePositiveRate], [1, 1]);
      expect(roc.map((point) => point.threshold).toSet(), hasLength(6));
      expect(formatMl4Percent(0.625), '62.5%');
    });

    test('cross-validation trains each fold only against the other folds', () {
      final samples = makeMl4Data();
      final folds = makeMl4Folds(samples, 4);
      final accuracies = calculateMl4FoldAccuracies(samples, folds);
      expect(accuracies, hasLength(4));
      expect(accuracies.every((value) => value >= 0 && value <= 1), isTrue);
      expect(calculateMl4FoldAccuracies(samples, folds), accuracies);
    });
  });

  group('ML-4 experiment curriculum and wiring', () {
    test('has live model-evaluation simulation and complete lab content', () {
      expect(ml4Experiment.id, 25);
      expect(ml4Experiment.code, 'ML-4');
      expect(ml4Experiment.stage, StageId.ml);
      expect(ml4Experiment.slug, 'ml-4-model-evaluation-and-cross-validation');
      expect(ml4Experiment.title, 'Model Evaluation & Cross-Validation');
      expect(ml4Experiment.simStatus, SimStatus.live);
      expect(ml4Experiment.simulationBuilder, isNotNull);
      expect(ml4Experiment.theory, hasLength(4));
      expect(ml4Experiment.procedure, hasLength(5));
      expect(ml4Experiment.preTest, hasLength(5));
      expect(ml4Experiment.postTest, hasLength(10));
      expect(ml4Experiment.references, hasLength(3));
      expect(ml4Experiment.glossary.map((term) => term.term), [
        'MCAR / MAR / MNAR',
        'MICE',
        'KNN Imputation',
        'Missingness Indicator',
      ]);
      for (final question in [
        ...ml4Experiment.preTest,
        ...ml4Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-4 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to evaluation controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml4Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Model Evaluation & Cross-Validation'),
            findsOneWidget,
          );
          expect(find.text('One train/test split'), findsOneWidget);
          expect(find.text('K-fold validation'), findsOneWidget);
          expect(
            find.text('Confusion matrix · actual rows, predicted columns'),
            findsOneWidget,
          );
          expect(find.text('ROC and score variation'), findsOneWidget);
          expect(find.text('Drawn samples: 0'), findsNothing);
          expect(tester.takeException(), isNull);

          final foldTwo = find.text('Fold 2 · 17');
          await tester.ensureVisible(foldTwo);
          await tester.tap(foldTwo);
          await tester.pumpAndSettle();
          expect(
            find.text('Selected validation round: fold 2.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          final thresholdSlider = find.descendant(
            of: find.byType(SimSlider).at(3),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(thresholdSlider);
          await tester.drag(thresholdSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('0.95'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final foldSlider = find.descendant(
            of: find.byType(SimSlider).at(1),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(foldSlider);
          await tester.drag(foldSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('Fold 8 · 10'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final positiveSlider = find.descendant(
            of: find.byType(SimSlider).at(2),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(positiveSlider);
          await tester.drag(positiveSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('80%'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
