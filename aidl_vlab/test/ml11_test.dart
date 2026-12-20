import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_11_ensemble_learning.dart';
import 'package:aidl_vlab/experiments/ml/ml_11_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_11_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-11 ensemble math parity', () {
    test('matches the source seeded PRNG sequence', () {
      final random = createMl11Random(512);
      expect(random(), closeTo(0.8801558439154178, 1e-15));
      expect(random(), closeTo(0.46591121167875826, 1e-15));
      expect(random(), closeTo(0.4738763798959553, 1e-15));
    });

    test('generates seeded class datasets and identical stratified splits', () {
      for (final dataset in Ml11Dataset.values) {
        final points = makeMl11Dataset(kind: dataset);
        expect(points, hasLength(72));
        expect(points.where((point) => point.label == 0), hasLength(36));
        expect(points.where((point) => point.label == 1), hasLength(36));
        expect(
          points.map((point) => (point.id, point.x, point.y)),
          makeMl11Dataset(kind: dataset)
              .map((point) => (point.id, point.x, point.y)),
        );
      }

      final points = makeMl11Dataset();
      expect(
        points.map((point) => (point.id, point.x, point.y)),
        isNot(
          makeMl11Dataset(seed: 513)
              .map((point) => (point.id, point.x, point.y)),
        ),
      );
      final split = splitMl11Data(points);
      expect(split.train, hasLength(54));
      expect(split.test, hasLength(18));
      expect(split.train.where((point) => point.label == 0), hasLength(27));
      expect(split.train.where((point) => point.label == 1), hasLength(27));
      expect(split.test.where((point) => point.label == 0), hasLength(9));
      expect(split.test.where((point) => point.label == 1), hasLength(9));
      expect(labelMl11Dataset(Ml11Dataset.circles), 'Concentric circles');
      expect(() => splitMl11Data(points, testFraction: 0), throwsArgumentError);
    });

    test(
      'fits a reproducible three-method run and normalized AdaBoost weights',
      () {
        final split = splitMl11Data(makeMl11Dataset());
        final train = toMl11Samples(split.train);
        final test = toMl11Samples(split.test);
        final run = buildMl11Ensembles(
          train: train,
          test: test,
          count: 6,
          depth: 2,
          learningRate: 0.2,
          datasetSeed: 3,
        );
        final repeat = buildMl11Ensembles(
          train: train,
          test: test,
          count: 6,
          depth: 2,
          learningRate: 0.2,
          datasetSeed: 3,
        );

        expect(run.forest, hasLength(6));
        expect(run.gradient, hasLength(6));
        expect(run.curve, hasLength(7));
        expect(run.curve.map((point) => point.step), [0, 1, 2, 3, 4, 5, 6]);
        expect(run.curve.first.forest.train, 0.5);
        expect(run.curve.first.forest.test, 0.5);
        expect(run.priorClass, 1);
        expect(run.initialLogit, closeTo(0, 1e-12));
        expect(
          run.forest.map((learner) => learner.uniqueBootstrapSamples),
          repeat.forest.map((learner) => learner.uniqueBootstrapSamples),
        );
        expect(
          run.forest.map((learner) => learner.tree.threshold),
          repeat.forest.map((learner) => learner.tree.threshold),
        );
        expect(
          run.forest.every(
            (learner) =>
                learner.uniqueBootstrapSamples <= train.length &&
                learner.outOfBagSamples ==
                    train.length - learner.uniqueBootstrapSamples,
          ),
          isTrue,
        );
        expect(run.ada, isNotEmpty);
        for (final learner in run.ada) {
          expect(learner.weight, greaterThan(0));
          expect(learner.weightedError, inInclusiveRange(0, 0.5));
          expect(
            learner.weightsBefore.fold<double>(0, (a, b) => a + b),
            closeTo(1, 1e-10),
          );
          expect(
            learner.weightsAfter.fold<double>(0, (a, b) => a + b),
            closeTo(1, 1e-10),
          );
        }
        for (final point in run.curve) {
          for (final method in Ml11Method.values) {
            expect(point.forMethod(method).train, inInclusiveRange(0, 1));
            expect(point.forMethod(method).test, inInclusiveRange(0, 1));
          }
        }
        expect(
          () => buildMl11Ensembles(train: const [], test: test),
          throwsArgumentError,
        );
        expect(
          () => buildMl11Ensembles(train: train, test: test, count: 0),
          throwsArgumentError,
        );
      },
    );

    test('predicts forest, AdaBoost, and logistic residual tree ensembles', () {
      final split = splitMl11Data(
        makeMl11Dataset(kind: Ml11Dataset.separable, noise: 0.1),
      );
      final train = toMl11Samples(split.train);
      final test = toMl11Samples(split.test);
      final run = buildMl11Ensembles(
        train: train,
        test: test,
        count: 4,
        depth: 2,
        learningRate: 0.15,
      );
      final sample = test.first;

      expect(
        predictMl11ForestProbability(
          run.forest,
          sample.features,
          4,
          run.priorClass,
        ),
        inInclusiveRange(0, 1),
      );
      expect(
        predictMl11ForestProbability(
          run.forest,
          sample.features,
          0,
          run.priorClass,
        ),
        run.priorClass.toDouble(),
      );
      expect(
        predictMl11AdaClass(run.ada, sample.features, 4, run.priorClass),
        inInclusiveRange(0, 1),
      );
      expect(
        predictMl11GradientProbability(
          run.gradient,
          sample.features,
          4,
          0.15,
          run.initialLogit,
        ),
        inInclusiveRange(0, 1),
      );
      expect(ml11Sigmoid(100), closeTo(1, 1e-12));
      expect(ml11Sigmoid(-100), closeTo(0, 1e-12));
      expect(
        calculateMl11Accuracy(run, Ml11Method.gradient, test, 4, 0.15),
        inInclusiveRange(0, 1),
      );
    });

    test(
      'builds probability boundaries, residual history, and learner details',
      () {
        final split = splitMl11Data(makeMl11Dataset());
        final train = toMl11Samples(split.train);
        final test = toMl11Samples(split.test);
        final run = buildMl11Ensembles(
          train: train,
          test: test,
          count: 4,
          depth: 2,
          learningRate: 0.2,
        );
        final visualization = calculateMl11Visualization(
          run: run,
          train: train,
          test: test,
          step: 3,
          learningRate: 0.2,
        );
        expect(visualization.boundaries, hasLength(3));
        for (final method in Ml11Method.values) {
          final boundary = visualization.boundaryFor(method);
          expect(boundary, hasLength(ml11GridRows));
          expect(
            boundary.every((row) => row.length == ml11GridColumns),
            isTrue,
          );
          expect(
            boundary
                .expand((row) => row)
                .every((label) => label == 0 || label == 1),
            isTrue,
          );
        }
        expect(visualization.reference?.id, test.first.id);
        expect(visualization.gradientResiduals, hasLength(4));
        expect(
          visualization.gradientResiduals.every(
            (residual) => residual >= -1 && residual <= 1,
          ),
          isTrue,
        );
        expect(
          calculateMl11PlotBounds([...train, ...test]).xMax,
          greaterThan(calculateMl11PlotBounds([...train, ...test]).xMin),
        );

        final reference = visualization.reference!;
        final votes = calculateMl11ForestVotes(run, reference, 3);
        expect(votes, hasLength(3));
        expect(
          votes.every((vote) => vote.prediction == 0 || vote.prediction == 1),
          isTrue,
        );
        final weights = calculateMl11AdaWeights(train, run.ada, 3);
        expect(weights, hasLength(train.length));
        final top = calculateMl11TopWeightedSamples(train, weights);
        expect(top, hasLength(5));
        expect(top.first.weight, greaterThanOrEqualTo(top.last.weight));
        expect(
          calculateMl11GradientCorrection(
            run: run,
            reference: reference,
            step: 3,
            learningRate: 0.2,
          ).isFinite,
          isTrue,
        );
        expect(formatMl11Percent(0.625), '62.5%');
        expect(labelMl11Method(Ml11Method.ada), 'AdaBoost');
      },
    );
  });

  group('ML-11 experiment curriculum and wiring', () {
    test('has live ensemble experiment and complete lab content', () {
      expect(ml11Experiment.id, 32);
      expect(ml11Experiment.code, 'ML-11');
      expect(ml11Experiment.stage, StageId.ml);
      expect(ml11Experiment.slug, 'ml-11-ensemble-learning');
      expect(ml11Experiment.title, 'Ensemble Learning');
      expect(ml11Experiment.simStatus, SimStatus.live);
      expect(ml11Experiment.simulationBuilder, isNotNull);
      expect(ml11Experiment.theory, hasLength(4));
      expect(ml11Experiment.procedure, hasLength(5));
      expect(ml11Experiment.preTest, hasLength(5));
      expect(ml11Experiment.postTest, hasLength(10));
      expect(ml11Experiment.references, hasLength(3));
      expect(ml11Experiment.glossary.map((term) => term.term), [
        'Gradient Boosting',
        'Shrinkage',
        'One-Hot Encoding',
        'Feature Pipeline',
      ]);
      for (final question in [
        ...ml11Experiment.preTest,
        ...ml11Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-11 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to ensemble controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml11Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Ensemble Learning'), findsOneWidget);
          expect(find.text('Accuracy at learner step 6'), findsOneWidget);
          expect(find.text('Test error as learners are added'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final dataset = find.byType(DropdownButton<Ml11Dataset>);
          await tester.ensureVisible(dataset);
          await tester.tap(dataset);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Concentric circles').last);
          await tester.pumpAndSettle();
          expect(find.text('Concentric circles'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final stepSlider = find.descendant(
            of: find.byType(SimSlider).last,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(stepSlider);
          final sliderRect = tester.getRect(stepSlider);
          await tester.tapAt(
            Offset(
              sliderRect.left + sliderRect.width * 0.25,
              sliderRect.center.dy,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
