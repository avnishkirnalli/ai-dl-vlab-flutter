import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_10_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_10_sim.dart';
import 'package:aidl_vlab/experiments/ml/ml_10_random_forest.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-10 random forest math parity', () {
    test('matches the source seeded PRNG sequence', () {
      final random = createMl10Random(411);
      expect(random(), closeTo(0.8797895482275635, 1e-15));
      expect(random(), closeTo(0.9085836713202298, 1e-15));
      expect(random(), closeTo(0.13240303448401392, 1e-15));
    });

    test('reproduces seeded two-moons data and stratified holdout split', () {
      final points = makeMl10Dataset();
      expect(points, hasLength(110));
      expect(points.where((point) => point.label == 0), hasLength(55));
      expect(points.where((point) => point.label == 1), hasLength(55));
      expect(
        points.map((point) => (point.id, point.x, point.y)),
        makeMl10Dataset().map((point) => (point.id, point.x, point.y)),
      );
      expect(
        points.map((point) => (point.id, point.x, point.y)),
        isNot(
          makeMl10Dataset(seed: 412)
              .map((point) => (point.id, point.x, point.y)),
        ),
      );

      final split = splitMl10Data(points);
      expect(split.train, hasLength(84));
      expect(split.test, hasLength(26));
      expect(split.train.where((point) => point.label == 0), hasLength(42));
      expect(split.train.where((point) => point.label == 1), hasLength(42));
      expect(split.test.where((point) => point.label == 0), hasLength(13));
      expect(split.test.where((point) => point.label == 1), hasLength(13));
      expect(() => splitMl10Data(points, testFraction: 1), throwsArgumentError);
      expect(() => makeMl10Dataset(samplesPerClass: 1), throwsArgumentError);
    });

    test('engineers the source four-feature representation', () {
      expect(ml10FeatureValues(3, 4), [3, 4, 12, 5]);
      final sample = toMl10FeatureSamples([
        const Ml10Point(id: 7, x: 3, y: 4, label: 1),
      ]).single;
      expect(sample.id, 7);
      expect(sample.features, [3, 4, 12, 5]);
      expect(sample.label, 1);
    });

    test(
      'fits impurity-reducing decision trees and predicts leaf probabilities',
      () {
        final samples = [
          for (var index = 0; index < 8; index++)
            Ml10FeatureSample(
              id: index,
              features: [index.toDouble(), (index % 2).toDouble()],
              label: index < 4 ? 0 : 1,
            ),
        ];
        final tree = fitMl10ClassificationTree(
          samples: samples,
          maxDepth: 2,
          featuresPerSplit: 2,
          random: createMl10Random(19),
          minSamplesLeaf: 2,
        );
        expect(tree.feature, 0);
        expect(tree.gain, greaterThan(0));
        expect(tree.left, isNotNull);
        expect(tree.right, isNotNull);
        expect(tree.sampleCount, 8);
        expect(tree.classCounts, [4, 4]);
        expect(predictMl10TreeProbability(tree, [1, 1]), 0);
        expect(predictMl10TreeProbability(tree, [7, 1]), 1);
        expect(
          predictMl10TreeProbability(tree, [0, 0]),
          inInclusiveRange(0, 1),
        );

        final repeat = fitMl10ClassificationTree(
          samples: samples,
          maxDepth: 2,
          featuresPerSplit: 2,
          random: createMl10Random(19),
          minSamplesLeaf: 2,
        );
        expect(repeat.threshold, tree.threshold);
        expect(repeat.left?.probability, tree.left?.probability);
        expect(
          () => fitMl10ClassificationTree(
            samples: samples,
            maxDepth: -1,
            featuresPerSplit: 2,
            random: createMl10Random(1),
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'fits bootstrap forest, OOB votes, error curve, and feature importance',
      () {
        final points = makeMl10Dataset(
          samplesPerClass: 12,
          noise: 0.15,
          seed: 56,
        );
        final split = splitMl10Data(points, testFraction: 0.25, seed: 34);
        final train = toMl10FeatureSamples(split.train);
        final test = toMl10FeatureSamples(split.test);
        final forest = fitMl10Forest(
          trainSamples: train,
          testSamples: test,
          treeCount: 6,
          maxDepth: 3,
          featuresPerSplit: 2,
          bootstrap: true,
          noise: 0.15,
        );

        expect(forest.trees, hasLength(6));
        expect(forest.curve, hasLength(6));
        expect(forest.curve.map((point) => point.trees), [1, 2, 3, 4, 5, 6]);
        expect(forest.oobVotes, hasLength(train.length));
        expect(forest.oobVotes.any((votes) => votes[0] + votes[1] > 0), isTrue);
        expect(forest.curve.last.oob, inInclusiveRange(0, 1));
        expect(forest.curve.last.test, inInclusiveRange(0, 1));
        expect(forest.importance, hasLength(4));
        expect(forest.importance.every((value) => value >= 0), isTrue);
        final importanceTotal = forest.importance.fold<double>(
          0,
          (sum, value) => sum + value,
        );
        if (importanceTotal != 0) {
          expect(importanceTotal, closeTo(1, 1e-12));
        }
        expect(
          calculateMl10Accuracy(forest.trees, train),
          inInclusiveRange(0, 1),
        );
        expect(
          predictMl10ForestProbability(forest.trees, train.first.features),
          inInclusiveRange(0, 1),
        );
        expect(
          predictMl10ForestProbability(const [], train.first.features),
          0.5,
        );

        final withoutBootstrap = fitMl10Forest(
          trainSamples: train,
          testSamples: test,
          treeCount: 3,
          maxDepth: 2,
          featuresPerSplit: 2,
          bootstrap: false,
          noise: 0.15,
        );
        expect(
          withoutBootstrap.curve.every((point) => point.oob == null),
          isTrue,
        );
        expect(
          withoutBootstrap.oobVotes.every((votes) => votes[0] + votes[1] == 0),
          isTrue,
        );
        expect(
          () => fitMl10Forest(
            trainSamples: train,
            testSamples: test,
            treeCount: 0,
          ),
          throwsArgumentError,
        );
      },
    );

    test('creates tree layout, probability grid, and percent formatting', () {
      const leaf = Ml10TreeNode(
        depth: 0,
        sampleCount: 3,
        classCounts: [1, 2],
        probability: 2 / 3,
        gain: 0,
      );
      final layout = makeMl10TreeLayout(leaf);
      expect(layout.width, 560);
      expect(layout.height, 92);
      expect(layout.nodes, hasLength(1));
      expect(layout.edges, isEmpty);
      expect(layout.nodes.single.x, 280);

      final boundary = calculateMl10Boundary(const []);
      expect(boundary, hasLength(28 * 22));
      expect(boundary.first.probability, 0.5);
      expect(boundary.last.probability, 0.5);
      expect(
        () => calculateMl10Boundary(const [], rows: 0),
        throwsArgumentError,
      );
      expect(formatMl10Percent(0.625), '62.5%');
    });
  });

  group('ML-10 experiment curriculum and wiring', () {
    test('has live Random Forest simulation and complete lab content', () {
      expect(ml10Experiment.id, 31);
      expect(ml10Experiment.code, 'ML-10');
      expect(ml10Experiment.stage, StageId.ml);
      expect(ml10Experiment.slug, 'ml-10-random-forest');
      expect(ml10Experiment.title, 'Random Forest');
      expect(ml10Experiment.simStatus, SimStatus.live);
      expect(ml10Experiment.simulationBuilder, isNotNull);
      expect(ml10Experiment.theory, hasLength(4));
      expect(ml10Experiment.procedure, hasLength(5));
      expect(ml10Experiment.preTest, hasLength(5));
      expect(ml10Experiment.postTest, hasLength(10));
      expect(ml10Experiment.references, hasLength(3));
      expect(ml10Experiment.glossary.map((term) => term.term), [
        'Inertia (WCSS)',
        'DBSCAN',
        'Gaussian Mixture (GMM)',
        'Silhouette Score',
      ]);
      for (final question in [
        ...ml10Experiment.preTest,
        ...ml10Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-10 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to forest controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml10Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Random Forest'), findsOneWidget);
          expect(find.text('Forest decision boundary'), findsOneWidget);
          expect(find.text('One tree from the forest'), findsOneWidget);
          expect(find.text('Out-of-bag error'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final featureDropdown = find.byType(DropdownButton<int>);
          await tester.ensureVisible(featureDropdown);
          await tester.tap(featureDropdown);
          await tester.pumpAndSettle();
          await tester.tap(find.text('1 feature').last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final bootstrapSwitch = find.byType(SwitchListTile);
          await tester.ensureVisible(bootstrapSwitch);
          await tester.tap(bootstrapSwitch);
          await tester.pumpAndSettle();
          expect(find.text('Requires bootstrap sampling'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
