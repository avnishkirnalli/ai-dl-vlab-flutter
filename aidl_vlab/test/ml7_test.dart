import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_7_anomaly_detection.dart';
import 'package:aidl_vlab/experiments/ml/ml_7_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_7_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-7 anomaly detection math parity', () {
    test('generates deterministic normal clusters and injected anomalies', () {
      final points = makeMl7Data();
      expect(points, hasLength(80));
      expect(points.where((point) => point.anomaly), hasLength(8));
      expect(points.take(72).every((point) => !point.anomaly), isTrue);
      expect(points.skip(72).every((point) => point.anomaly), isTrue);
      expect(
        points.map((point) => point.x),
        makeMl7Data().map((point) => point.x),
      );
      expect(makeMl7Data(version: 1).first.x, isNot(points.first.x));
      expect(
        makeMl7Data(random: () => 0.5).map((point) => point.y).toSet(),
        isNotEmpty,
      );

      final custom = addMl7ManualAnomaly(points, x: 4, y: -3);
      expect(custom, hasLength(81));
      expect(custom.last.id, 80);
      expect(custom.last.anomaly, isTrue);
      expect(points, hasLength(80));
    });

    test(
      'computes unsuccessful-search correction and isolation path lengths',
      () {
        expect(averageMl7UnsuccessfulSearchLength(0), 0);
        expect(averageMl7UnsuccessfulSearchLength(1), 0);
        expect(averageMl7UnsuccessfulSearchLength(2), 1);
        expect(averageMl7UnsuccessfulSearchLength(3), closeTo(5 / 3, 1e-12));

        const tree = Ml7IsolationNode(
          sampleCount: 4,
          feature: 0,
          splitValue: 0,
          left: Ml7IsolationNode(sampleCount: 2),
          right: Ml7IsolationNode(sampleCount: 1),
        );
        expect(
          ml7PathLength(
            tree,
            const Ml7Point(id: 0, x: -1, y: 0, anomaly: false),
          ),
          2,
        );
        expect(
          ml7PathLength(tree, const Ml7Point(id: 1, x: 1, y: 0, anomaly: true)),
          1,
        );
        final fit = fitMl7IsolationTree(
          makeMl7Data().take(16).toList(),
          createMl7Random(1),
          4,
        );
        expect(fit.sampleCount, 16);
      },
    );

    test('scores with isolation trees and robust median/MAD statistics', () {
      final points = makeMl7Data();
      final scores = calculateMl7IsolationScores(
        points,
        treeCount: 12,
        subsampleSize: 24,
      );
      expect(scores, hasLength(80));
      expect(scores.every((score) => score >= 0 && score <= 1), isTrue);
      expect(
        calculateMl7IsolationScores(points, treeCount: 12, subsampleSize: 24),
        scores,
      );
      expect(calculateMl7IsolationScores(const []), isEmpty);
      expect(
        () => calculateMl7IsolationScores(points, treeCount: 0),
        throwsArgumentError,
      );

      final statistical = calculateMl7StatisticalScores(points);
      expect(statistical, hasLength(80));
      expect(
        statistical.every((score) => score.isFinite && score >= 0),
        isTrue,
      );
      expect(statistical, calculateMl7StatisticalScores(points));
      expect(calculateMl7StatisticalScores(const []), isEmpty);
    });

    test(
      'flags ranked contamination or robust threshold and calculates rates',
      () {
        const points = [
          Ml7Point(id: 0, x: 0, y: 0, anomaly: false),
          Ml7Point(id: 1, x: 1, y: 0, anomaly: true),
          Ml7Point(id: 2, x: 2, y: 0, anomaly: true),
          Ml7Point(id: 3, x: 3, y: 0, anomaly: false),
        ];
        const scores = [0.8, 0.8, 0.4, 0.1];
        final forest = evaluateMl7Points(
          points,
          scores,
          Ml7Method.isolation,
          25,
          9,
        );
        expect(
          forest.where((point) => point.detected).map((point) => point.id),
          [0],
        );
        final forestRates = calculateMl7Rates(forest);
        expect(forestRates.truePositive, 0);
        expect(forestRates.falsePositive, 1);
        expect(forestRates.falseNegative, 2);
        expect(forestRates.precision, 0);
        expect(forestRates.recall, 0);

        final statistical = evaluateMl7Points(
          points,
          scores,
          Ml7Method.statistical,
          25,
          0.5,
        );
        expect(
          statistical.where((point) => point.detected).map((point) => point.id),
          [0, 1],
        );
        expect(calculateMl7Rates(statistical).precision, 0.5);
        expect(calculateMl7Rates(statistical).recall, 0.5);
        expect(
          highestMl7Scores(statistical, count: 2).map((point) => point.id),
          [0, 1],
        );
        expect(
          () =>
              evaluateMl7Points(points, const [0], Ml7Method.isolation, 25, 1),
          throwsArgumentError,
        );
        expect(calculateMl7Rates(const <Ml7ScoredPoint>[]).precision, 0);
        expect(formatMl7Percent(0.625), '62.5%');
      },
    );

    test('maps taps within plot bounds to data and ignores outside taps', () {
      final center = mapMl7PlotTap(
        dx: 190,
        dy: 128,
        width: 380,
        height: 270,
        id: 80,
      );
      expect(center, isNotNull);
      expect(center!.id, 80);
      expect(center.x, closeTo(0, 1e-12));
      expect(center.y, closeTo(0, 1e-12));
      expect(
        mapMl7PlotTap(dx: 0, dy: 0, width: 380, height: 270, id: 1),
        isNull,
      );
    });
  });

  group('ML-7 experiment curriculum and wiring', () {
    test('has live anomaly-detection simulation and complete lab content', () {
      expect(ml7Experiment.id, 28);
      expect(ml7Experiment.code, 'ML-7');
      expect(ml7Experiment.stage, StageId.ml);
      expect(ml7Experiment.slug, 'ml-7-anomaly-detection');
      expect(ml7Experiment.title, 'Anomaly Detection');
      expect(ml7Experiment.simStatus, SimStatus.live);
      expect(ml7Experiment.simulationBuilder, isNotNull);
      expect(ml7Experiment.theory, hasLength(4));
      expect(ml7Experiment.procedure, hasLength(5));
      expect(ml7Experiment.preTest, hasLength(5));
      expect(ml7Experiment.postTest, hasLength(10));
      expect(ml7Experiment.references, hasLength(3));
      expect(ml7Experiment.glossary.map((term) => term.term), [
        'OLS',
        'Ridge Regression',
        'Lasso Regression',
        'Multicollinearity',
      ]);
      for (final question in [
        ...ml7Experiment.preTest,
        ...ml7Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-7 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to anomaly controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml7Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Anomaly Detection'), findsOneWidget);
          expect(find.text('Highest anomaly scores'), findsNWidgets(2));
          expect(find.text('8 injected anomalies'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final statisticalMethod = find.text(
            'Statistical rule · robust z-score',
          );
          await tester.ensureVisible(statisticalMethod);
          await tester.tap(statisticalMethod);
          await tester.pumpAndSettle();
          expect(find.text('Robust statistical rule'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final thresholdSlider = find.descendant(
            of: find.byType(SimSlider).at(1),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(thresholdSlider);
          await tester.drag(thresholdSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('4.0 z'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final plot = find.byType(SimPanel);
          await tester.ensureVisible(plot);
          final plotRect = tester.getRect(plot);
          await tester.tapAt(plotRect.center);
          await tester.pumpAndSettle();
          expect(find.text('9 injected anomalies'), findsOneWidget);
          expect(find.textContaining('Injected labels: 9'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final regenerate = find.text('Regenerate');
          await tester.ensureVisible(regenerate);
          await tester.tap(regenerate);
          await tester.pumpAndSettle();
          expect(find.text('8 injected anomalies'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
