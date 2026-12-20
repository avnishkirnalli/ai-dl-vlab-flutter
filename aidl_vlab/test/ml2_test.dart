import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_2_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_2_k_nearest_neighbors.dart';
import 'package:aidl_vlab/experiments/ml/ml_2_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-2 KNN math parity', () {
    test('generates reproducible two-moons data and stratified folds', () {
      final samples = makeMl2Dataset();
      final repeated = makeMl2Dataset();
      expect(samples, hasLength(90));
      expect(samples.where((point) => point.label == 0), hasLength(45));
      expect(samples.where((point) => point.label == 1), hasLength(45));
      expect(samples.map((point) => point.x), repeated.map((point) => point.x));
      expect(samples.map((point) => point.y), repeated.map((point) => point.y));
      expect(makeMl2Dataset(seed: 322).first.x, isNot(samples.first.x));
      expect(
        makeMl2Dataset(random: () => 0.5).map((point) => point.x),
        makeMl2Dataset(random: () => 0.5).map((point) => point.x),
      );

      final split = splitMl2Data(samples);
      expect(split.train, hasLength(68));
      expect(split.test, hasLength(22));
      expect(split.train.where((point) => point.label == 0), hasLength(34));
      expect(split.train.where((point) => point.label == 1), hasLength(34));
      expect(split.test.where((point) => point.label == 0), hasLength(11));
      expect(split.test.where((point) => point.label == 1), hasLength(11));
      expect(
        splitMl2Data(samples).test.map((point) => point.id),
        split.test.map((point) => point.id),
      );
    });

    test(
      'standardizes with training population statistics and handles constants',
      () {
        const points = [
          Ml2Point(id: 0, x: 0, y: 10, label: 0),
          Ml2Point(id: 1, x: 2, y: 10, label: 1),
        ];
        final scaled = standardizeMl2Points(points);
        expect(scaled.mean, [1, 10]);
        expect(scaled.deviation, [1, 1]);
        expect(scaled.values, [
          [-1, 0],
          [1, 0],
        ]);

        final unscaled = standardizeMl2Points(points, enabled: false);
        expect(unscaled.values, [
          [0, 10],
          [2, 10],
        ]);
        expect(unscaled.deviation, [1, 1]);
        expect(standardizeMl2Points(const []).values, isEmpty);
      },
    );

    test(
      'distance metrics, voting, exact matches, and edge cases are correct',
      () {
        const metricPoints = [
          Ml2Point(id: 0, x: 3, y: 3, label: 0),
          Ml2Point(id: 1, x: 5, y: 0, label: 1),
        ];
        const origin = Ml2Query(x: 0, y: 0);
        final euclidean = classifyMl2(
          training: metricPoints,
          query: origin,
          k: 1,
          metric: Ml2DistanceMetric.euclidean,
          voting: Ml2VotingMethod.equal,
          scaling: false,
        );
        final manhattan = classifyMl2(
          training: metricPoints,
          query: origin,
          k: 1,
          metric: Ml2DistanceMetric.manhattan,
          voting: Ml2VotingMethod.equal,
          scaling: false,
        );
        expect(euclidean.label, 0);
        expect(manhattan.label, 1);

        const exactPoints = [
          Ml2Point(id: 2, x: 0, y: 0, label: 1),
          Ml2Point(id: 3, x: 1, y: 0, label: 0),
        ];
        final equal = classifyMl2(
          training: exactPoints,
          query: origin,
          k: 2,
          metric: Ml2DistanceMetric.euclidean,
          voting: Ml2VotingMethod.equal,
          scaling: false,
        );
        final weighted = classifyMl2(
          training: exactPoints,
          query: origin,
          k: 2,
          metric: Ml2DistanceMetric.euclidean,
          voting: Ml2VotingMethod.distance,
          scaling: false,
        );
        expect(equal.label, 0);
        expect(weighted.label, 1);
        expect(weighted.neighbors, hasLength(2));

        final empty = classifyMl2(
          training: const [],
          query: origin,
          k: 5,
          metric: Ml2DistanceMetric.euclidean,
          voting: Ml2VotingMethod.equal,
          scaling: false,
        );
        expect(empty.label, 0);
        expect(empty.neighbors, isEmpty);
        expect(
          ml2Accuracy(
            training: metricPoints,
            testing: const [],
            k: 1,
            metric: Ml2DistanceMetric.euclidean,
            voting: Ml2VotingMethod.equal,
            scaling: false,
          ),
          0,
        );
      },
    );

    test('accuracy curve covers k values one to fifteen on a fixed split', () {
      final samples = makeMl2Dataset();
      final split = splitMl2Data(samples);
      final results = ml2AccuracyByK(
        training: split.train,
        testing: split.test,
        metric: Ml2DistanceMetric.euclidean,
        voting: Ml2VotingMethod.equal,
        scaling: false,
      );

      expect(results, hasLength(15));
      expect(results.first.k, 1);
      expect(results.last.k, 15);
      for (final result in results) {
        expect(result.train, inInclusiveRange(0, 1));
        expect(result.test, inInclusiveRange(0, 1));
      }
    });
  });

  group('ML-2 experiment curriculum and wiring', () {
    test('has live KNN simulation and complete lab content', () {
      expect(ml2Experiment.id, 23);
      expect(ml2Experiment.code, 'ML-2');
      expect(ml2Experiment.stage, StageId.ml);
      expect(ml2Experiment.slug, 'ml-2-k-nearest-neighbors');
      expect(ml2Experiment.title, 'K-Nearest Neighbors');
      expect(ml2Experiment.simStatus, SimStatus.live);
      expect(ml2Experiment.simulationBuilder, isNotNull);
      expect(ml2Experiment.theory, hasLength(4));
      expect(ml2Experiment.procedure, hasLength(5));
      expect(ml2Experiment.preTest, hasLength(5));
      expect(ml2Experiment.postTest, hasLength(10));
      expect(ml2Experiment.references, hasLength(3));
      expect(ml2Experiment.glossary.map((term) => term.term), [
        'Cross-Validation',
        'Confusion Matrix',
        'ROC-AUC',
        'Data Leakage',
      ]);

      for (final question in [
        ...ml2Experiment.preTest,
        ...ml2Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-2 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to KNN controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml2Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('K-Nearest Neighbors'), findsOneWidget);
          expect(find.text('Decision regions & neighbors'), findsOneWidget);
          expect(find.text('Accuracy across k'), findsOneWidget);
          expect(find.text('Drawn samples: 0'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final kSlider = find.descendant(
            of: find.byType(SimSlider).first,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(kSlider);
          await tester.drag(kSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('Neighbors (k): 15'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final manhattan = find.text('Manhattan');
          await tester.ensureVisible(manhattan);
          await tester.tap(manhattan);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final scalingSwitch = find.byType(Switch).first;
          await tester.ensureVisible(scalingSwitch);
          await tester.tap(scalingSwitch);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final drawMode = find.text('Draw Class 0');
          await tester.ensureVisible(drawMode);
          await tester.tap(drawMode);
          await tester.pumpAndSettle();
          final plot = find.byType(SimTouch);
          await tester.ensureVisible(plot);
          await tester.tap(plot);
          await tester.pumpAndSettle();
          expect(find.text('Drawn samples: 1'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final clear = find.text('Clear drawn points');
          await tester.ensureVisible(clear);
          await tester.tap(clear);
          await tester.pumpAndSettle();
          expect(find.text('Drawn samples: 0'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
