import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_5_principal_component_analysis.dart';
import 'package:aidl_vlab/experiments/ml/ml_5_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_5_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-5 PCA math parity', () {
    test(
      'generates reproducible rotated clouds and supports injected RNGs',
      () {
        final points = makeMl5Cloud(100, 30, 0.35, 271);
        expect(points, hasLength(100));
        expect(points.first.id, 0);
        expect(points.last.id, 99);
        expect(
          points.map((point) => point.x),
          makeMl5Cloud(100, 30, 0.35, 271).map((point) => point.x),
        );
        expect(makeMl5Cloud(100, 30, 0.35, 272).first.x, isNot(points.first.x));
        expect(
          makeMl5Cloud(4, 0, 0.35, 271, startId: 20).map((point) => point.id),
          [20, 21, 22, 23],
        );
        final injected = makeMl5Cloud(5, 0, 0.35, 271, random: () => 0.5);
        expect(injected.map((point) => point.y).toSet(), hasLength(1));
        expect(() => makeMl5Cloud(-1, 0, 0.5, 1), throwsArgumentError);
      },
    );

    test(
      'computes sample covariance, ordered eigenpairs, and explained variance',
      () {
        const points = [
          Ml5Point(id: 0, x: -2, y: -1),
          Ml5Point(id: 1, x: -2, y: 1),
          Ml5Point(id: 2, x: 2, y: -1),
          Ml5Point(id: 3, x: 2, y: 1),
        ];
        final analysis = analyzeMl5Points(points);
        expect([analysis.mean.x, analysis.mean.y], [0, 0]);
        expect(analysis.covariance[0][0], closeTo(16 / 3, 1e-12));
        expect(analysis.covariance[0][1], 0);
        expect(analysis.covariance[1][0], 0);
        expect(analysis.covariance[1][1], closeTo(4 / 3, 1e-12));
        expect(analysis.eigenvalues[0], closeTo(16 / 3, 1e-12));
        expect(analysis.eigenvalues[1], closeTo(4 / 3, 1e-12));
        expect([analysis.first.x, analysis.first.y], [1, 0]);
        expect([analysis.second.x, analysis.second.y], [0, 1]);
        expect(analysis.explained[0], closeTo(0.8, 1e-12));
        expect(analysis.explained[1], closeTo(0.2, 1e-12));

        const rotated = [
          Ml5Point(id: 0, x: -1, y: -1),
          Ml5Point(id: 1, x: 1, y: 1),
        ];
        final rotatedAnalysis = analyzeMl5Points(rotated);
        expect(rotatedAnalysis.eigenvalues, [4, 0]);
        expect(rotatedAnalysis.first.x, closeTo(1 / math.sqrt(2), 1e-10));
        expect(rotatedAnalysis.first.y, closeTo(1 / math.sqrt(2), 1e-10));
        expect(rotatedAnalysis.explained, [1, 0]);

        const constant = [
          Ml5Point(id: 0, x: 4, y: -2),
          Ml5Point(id: 1, x: 4, y: -2),
        ];
        expect(analyzeMl5Points(constant).explained, [0.5, 0.5]);
        expect(() => analyzeMl5Points(const []), throwsArgumentError);
      },
    );

    test('projection and reconstruction error match orthogonal geometry', () {
      const points = [
        Ml5Point(id: 0, x: -2, y: -1),
        Ml5Point(id: 1, x: -2, y: 1),
        Ml5Point(id: 2, x: 2, y: -1),
        Ml5Point(id: 3, x: 2, y: 1),
      ];
      final analysis = analyzeMl5Points(points);
      final projections = projectMl5OntoFirstComponent(points, analysis);
      expect(projections.map((point) => (point.x, point.y)), [
        (-2.0, 0.0),
        (-2.0, 0.0),
        (2.0, 0.0),
        (2.0, 0.0),
      ]);
      expect(calculateMl5ReconstructionError(points, projections), 1);
      expect(calculateMl5ReconstructionError(const [], const []), 0);
      expect(
        () => calculateMl5ReconstructionError(points, const []),
        throwsArgumentError,
      );
      expect(formatMl5Percent(0.875), '87.5%');
    });
  });

  group('ML-5 experiment curriculum and wiring', () {
    test('has live PCA simulation and complete lab content', () {
      expect(ml5Experiment.id, 26);
      expect(ml5Experiment.code, 'ML-5');
      expect(ml5Experiment.stage, StageId.ml);
      expect(ml5Experiment.slug, 'ml-5-principal-component-analysis');
      expect(ml5Experiment.title, 'Principal Component Analysis');
      expect(ml5Experiment.simStatus, SimStatus.live);
      expect(ml5Experiment.simulationBuilder, isNotNull);
      expect(ml5Experiment.theory, hasLength(4));
      expect(ml5Experiment.procedure, hasLength(5));
      expect(ml5Experiment.preTest, hasLength(5));
      expect(ml5Experiment.postTest, hasLength(10));
      expect(ml5Experiment.references, hasLength(3));
      expect(ml5Experiment.glossary.map((term) => term.term), [
        'Isolation Forest',
        'Local Outlier Factor',
        'Contamination Rate',
        'False Alarm Rate',
      ]);
      for (final question in [
        ...ml5Experiment.preTest,
        ...ml5Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-5 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to PCA controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml5Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Principal Component Analysis'), findsOneWidget);
          expect(find.text('Principal component directions'), findsOneWidget);
          expect(find.text('Covariance matrix'), findsOneWidget);
          expect(find.text('PC1 EXPLAINED VARIANCE'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final addSample = find.text('Add a new sample');
          await tester.ensureVisible(addSample);
          await tester.tap(addSample);
          await tester.pumpAndSettle();
          expect(find.text('1 new sample added to the cloud'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final projectionSwitch = find.byType(Switch).first;
          await tester.ensureVisible(projectionSwitch);
          await tester.tap(projectionSwitch);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final countSlider = find.descendant(
            of: find.byType(SimSlider).at(2),
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(countSlider);
          await tester.drag(countSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('200'), findsOneWidget);
          expect(find.text('0 new samples added to the cloud'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
