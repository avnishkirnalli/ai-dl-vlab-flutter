import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_1_decision_tree_visualization_and_overfitting.dart';
import 'package:aidl_vlab/experiments/ml/ml_1_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_1_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-1 math parity', () {
    test('Gini and entropy handle pure, mixed, and empty nodes', () {
      expect(ml1Impurity([0, 0], Ml1Criterion.gini), 0);
      expect(ml1Impurity([4, 0], Ml1Criterion.gini), 0);
      expect(ml1Impurity([1, 1], Ml1Criterion.gini), closeTo(0.5, 1e-12));
      expect(ml1Impurity([1, 1], Ml1Criterion.entropy), closeTo(1, 1e-12));
      expect(ml1Impurity([3, 1], Ml1Criterion.gini), closeTo(0.375, 1e-12));
      expect(
        ml1Impurity([3, 1], Ml1Criterion.entropy),
        closeTo(0.8112781244591328, 1e-12),
      );
    });

    test('two-moons data and stratified split are reproducible', () {
      final first = createMl1Dataset();
      final second = createMl1Dataset();
      final alternateSeed = createMl1Dataset(seed: 432);
      final injectedRandom = createMl1Dataset(random: () => 0.5);
      expect(first, hasLength(160));
      expect(first.map((sample) => sample.x), second.map((sample) => sample.x));
      expect(first.map((sample) => sample.y), second.map((sample) => sample.y));
      expect(alternateSeed.first.x, isNot(first.first.x));
      expect(
        injectedRandom.map((sample) => sample.x),
        createMl1Dataset(random: () => 0.5).map((sample) => sample.x),
      );
      expect(first.map((sample) => sample.label).toSet(), {0, 1});

      final split = splitMl1Dataset(first);
      expect(split.train, hasLength(120));
      expect(split.test, hasLength(40));
      expect(split.train.where((sample) => sample.label == 0), hasLength(60));
      expect(split.train.where((sample) => sample.label == 1), hasLength(60));
      expect(split.test.where((sample) => sample.label == 0), hasLength(20));
      expect(split.test.where((sample) => sample.label == 1), hasLength(20));
      expect(
        splitMl1Dataset(first).test.map((sample) => sample.id),
        split.test.map((sample) => sample.id),
      );
    });

    test(
      'tree chooses the best threshold and respects depth and leaf limits',
      () {
        const samples = [
          Ml1Sample(id: 0, x: 0, y: 0, label: 0),
          Ml1Sample(id: 1, x: 1, y: 0, label: 0),
          Ml1Sample(id: 2, x: 2, y: 0, label: 1),
          Ml1Sample(id: 3, x: 3, y: 0, label: 1),
        ];

        final tree = fitMl1Tree(
          samples,
          maxDepth: 1,
          minSamplesLeaf: 1,
          criterion: Ml1Criterion.gini,
        );
        expect(tree.feature, 0);
        expect(tree.threshold, 1.5);
        expect(tree.left!.predictedClass, 0);
        expect(tree.right!.predictedClass, 1);
        expect(ml1Accuracy(tree, samples), 1);
        expect(ml1CountNodes(tree), 3);
        expect(ml1CountLeaves(tree), 2);
        expect(ml1TreeDepth(tree), 1);

        final depthLimited = fitMl1Tree(
          samples,
          maxDepth: 0,
          minSamplesLeaf: 1,
          criterion: Ml1Criterion.entropy,
        );
        expect(depthLimited.isLeaf, isTrue);
        expect(depthLimited.predictedClass, 0);

        final leafLimited = fitMl1Tree(
          samples,
          maxDepth: 5,
          minSamplesLeaf: 3,
          criterion: Ml1Criterion.gini,
        );
        expect(leafLimited.isLeaf, isTrue);
        expect(ml1Accuracy(leafLimited, const []), 0);

        final emptyTree = fitMl1Tree(
          const [],
          maxDepth: 3,
          minSamplesLeaf: 1,
          criterion: Ml1Criterion.gini,
        );
        expect(emptyTree.isLeaf, isTrue);
        expect(emptyTree.predictedClass, 0);
        expect(ml1CountNodes(emptyTree), 1);
      },
    );

    test('depth curve evaluates depths one through eight on a fixed split', () {
      final samples = createMl1Dataset();
      final split = splitMl1Dataset(samples);
      final results = ml1AccuracyByDepth(
        train: split.train,
        test: split.test,
        minSamplesLeaf: 3,
        criterion: Ml1Criterion.gini,
      );

      expect(results, hasLength(8));
      expect(results.first.depth, 1);
      expect(results.last.depth, 8);
      for (final result in results) {
        expect(result.train, inInclusiveRange(0, 1));
        expect(result.test, inInclusiveRange(0, 1));
      }
    });
  });

  group('ML-1 experiment curriculum and wiring', () {
    test('preserves metadata and provides the complete lab content', () {
      expect(ml1Experiment.id, 22);
      expect(ml1Experiment.code, 'ML-1');
      expect(ml1Experiment.stage, StageId.ml);
      expect(
        ml1Experiment.slug,
        'ml-1-decision-tree-visualization-and-overfitting',
      );
      expect(ml1Experiment.simStatus, SimStatus.live);
      expect(ml1Experiment.simulationBuilder, isNotNull);
      expect(ml1Experiment.theory, hasLength(4));
      expect(ml1Experiment.procedure, hasLength(5));
      expect(ml1Experiment.preTest, hasLength(5));
      expect(ml1Experiment.postTest, hasLength(10));
      expect(ml1Experiment.references, hasLength(3));
      expect(ml1Experiment.glossary.map((term) => term.term), [
        'Gini Impurity',
        'Information Gain',
        'Cost-Complexity Pruning',
        'Leaf Node',
      ]);

      for (final question in [
        ...ml1Experiment.preTest,
        ...ml1Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-1 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to model controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml1Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Decision boundary'), findsOneWidget);
          expect(find.text('Trained decision tree'), findsOneWidget);
          expect(find.text('Accuracy versus tree depth'), findsOneWidget);
          expect(find.text('Training accuracy'), findsOneWidget);
          expect(find.text('Test accuracy'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final depthSlider = find.descendant(
            of: find.byType(SimSlider).first,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(depthSlider);
          final depthRect = tester.getRect(depthSlider);
          await tester.tapAt(Offset(depthRect.right - 8, depthRect.center.dy));
          await tester.pumpAndSettle();
          expect(find.textContaining('Maximum depth 5'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final entropy = find.text('Entropy');
          await tester.ensureVisible(entropy);
          await tester.tap(entropy);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Maximum depth 5 · Entropy'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          final noiseSlider = find.descendant(
            of: find.byType(SimSlider).last,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(noiseSlider);
          await tester.drag(noiseSlider, const Offset(80, 0));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
