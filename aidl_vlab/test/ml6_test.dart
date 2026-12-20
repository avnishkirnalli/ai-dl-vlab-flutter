import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ml/ml_6_missing_data_imputation.dart';
import 'package:aidl_vlab/experiments/ml/ml_6_math.dart';
import 'package:aidl_vlab/experiments/ml/ml_6_sim.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ML-6 missing data math parity', () {
    test('creates deterministic target rows and both missingness masks', () {
      final rows = makeMl6Rows();
      expect(rows, hasLength(72));
      expect(rows.first.id, 0);
      expect(rows.last.id, 71);
      expect(
        rows.every((row) => row.original >= 0 && row.original <= 10),
        isTrue,
      );
      expect(
        rows.map((row) => row.original),
        makeMl6Rows().map((row) => row.original),
      );
      expect(
        makeMl6Rows(random: () => 0.5).map((row) => row.featureA).toSet(),
        hasLength(1),
      );

      final mcar = createMl6MissingMask(rows, 20, Ml6Mechanism.mcar);
      expect(mcar, hasLength(14));
      expect(createMl6MissingMask(rows, 20, Ml6Mechanism.mcar), mcar);
      expect(
        createMl6MissingMask(rows, 20, Ml6Mechanism.mcar, random: () => 0.5),
        createMl6MissingMask(rows, 20, Ml6Mechanism.mcar, random: () => 0.5),
      );

      final dependent = createMl6MissingMask(
        rows,
        20,
        Ml6Mechanism.featureDependent,
      );
      expect(dependent, hasLength(14));
      final expectedIds = rows.toList()
        ..sort((first, second) {
          final byFeature = second.featureB.compareTo(first.featureB);
          return byFeature != 0 ? byFeature : first.id.compareTo(second.id);
        });
      expect(dependent, expectedIds.take(14).map((row) => row.id).toSet());
      expect(
        maskMl6Rows(
          rows,
          dependent,
        ).where((row) => row.missing).map((row) => row.row.id).toSet(),
        dependent,
      );
    });

    test(
      'mean, median, and standardized KNN imputation score hidden truth',
      () {
        const rows = [
          Ml6MaskedRow(
            row: Ml6Row(id: 0, featureA: 0, featureB: 0, original: 2),
            missing: true,
          ),
          Ml6MaskedRow(
            row: Ml6Row(id: 1, featureA: 0, featureB: 0, original: 4),
            missing: false,
          ),
          Ml6MaskedRow(
            row: Ml6Row(id: 2, featureA: 10, featureB: 10, original: 10),
            missing: false,
          ),
          Ml6MaskedRow(
            row: Ml6Row(id: 3, featureA: 10, featureB: 10, original: 8),
            missing: true,
          ),
        ];
        final results = calculateMl6Imputations(rows);
        expect(results[Ml6Method.mean].values, [7, 4, 10, 7]);
        expect(results[Ml6Method.median].values, [7, 4, 10, 7]);
        expect(results[Ml6Method.mean].rmse, closeTo(math.sqrt(13), 1e-12));
        expect(results[Ml6Method.mean].mae, 3);
        expect(results[Ml6Method.knn].values, [4, 4, 10, 10]);
        expect(results[Ml6Method.knn].rmse, 2);
        expect(results[Ml6Method.knn].mae, 2);

        const emptyObserved = [
          Ml6MaskedRow(
            row: Ml6Row(id: 0, featureA: 1, featureB: 1, original: 5),
            missing: true,
          ),
        ];
        final fallback = calculateMl6Imputations(emptyObserved);
        expect(fallback[Ml6Method.mean].values, [0]);
        expect(fallback[Ml6Method.median].values, [0]);
        expect(fallback[Ml6Method.knn].values, [0]);
        expect(fallback[Ml6Method.mean].rmse, 5);
      },
    );

    test('KNN averages exact matches and handles constant feature scales', () {
      const rows = [
        Ml6MaskedRow(
          row: Ml6Row(id: 0, featureA: 2, featureB: 5, original: 99),
          missing: true,
        ),
        Ml6MaskedRow(
          row: Ml6Row(id: 1, featureA: 2, featureB: 5, original: 4),
          missing: false,
        ),
        Ml6MaskedRow(
          row: Ml6Row(id: 2, featureA: 2, featureB: 5, original: 6),
          missing: false,
        ),
        Ml6MaskedRow(
          row: Ml6Row(id: 3, featureA: 9, featureB: 5, original: 10),
          missing: false,
        ),
      ];
      expect(calculateMl6Imputations(rows)[Ml6Method.knn].values.first, 5);
      expect(calculateMl6Imputations(const []).byMethod.keys, Ml6Method.values);
    });

    test('computes downstream prediction comparison and score histograms', () {
      final rows = makeMl6Rows();
      final missing = createMl6MissingMask(rows, 20, Ml6Mechanism.mcar);
      final downstream = calculateMl6Downstream(rows, missing, Ml6Method.knn);
      expect(downstream.observedOnlyRmse.isFinite, isTrue);
      expect(downstream.imputedRmse.isFinite, isTrue);
      expect(
        calculateMl6Downstream(rows, missing, Ml6Method.knn).imputedRmse,
        downstream.imputedRmse,
      );

      expect(histogramMl6Scores([0, 0.9, 1, 9.9, 10, 11]), [
        2,
        1,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        3,
      ]);
      expect(histogramMl6Scores(const []), List<int>.filled(10, 0));
      expect(
        () => histogramMl6Scores(const [], binCount: 0),
        throwsArgumentError,
      );
      expect(labelMl6Method(Ml6Method.knn), 'K-nearest neighbors');
      expect(formatMl6Score(1.256), '1.26');
    });
  });

  group('ML-6 experiment curriculum and wiring', () {
    test('has live imputation simulation and complete lab content', () {
      expect(ml6Experiment.id, 27);
      expect(ml6Experiment.code, 'ML-6');
      expect(ml6Experiment.stage, StageId.ml);
      expect(ml6Experiment.slug, 'ml-6-missing-data-imputation');
      expect(ml6Experiment.title, 'Missing Data Imputation');
      expect(ml6Experiment.simStatus, SimStatus.live);
      expect(ml6Experiment.simulationBuilder, isNotNull);
      expect(ml6Experiment.theory, hasLength(4));
      expect(ml6Experiment.procedure, hasLength(5));
      expect(ml6Experiment.preTest, hasLength(5));
      expect(ml6Experiment.postTest, hasLength(10));
      expect(ml6Experiment.references, hasLength(3));
      expect(ml6Experiment.glossary.map((term) => term.term), [
        'Bagging',
        'Out-of-Bag (OOB)',
        'Feature Subsampling',
        'Stacking',
      ]);
      for (final question in [
        ...ml6Experiment.preTest,
        ...ml6Experiment.postTest,
      ]) {
        expect(question.options, hasLength(4));
        expect(question.answer, inInclusiveRange(0, 3));
        expect(question.explanation, isNotEmpty);
      }
    });
  });

  group('ML-6 simulation mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and responds to imputation controls at ${size.width.toInt()}x${size.height.toInt()}',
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
                body: SingleChildScrollView(child: Ml6Simulation()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Missing Data Imputation'), findsOneWidget);
          expect(find.text('Original → missing → imputed'), findsOneWidget);
          expect(find.text('Distribution and error'), findsOneWidget);
          expect(find.text('HIDDEN VALUES'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final median = find.text('Median').first;
          await tester.ensureVisible(median);
          await tester.tap(median);
          await tester.pumpAndSettle();
          expect(find.text('MEDIAN RMSE'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final featureMask = find.text('Feature-dependent · high B');
          await tester.ensureVisible(featureMask);
          await tester.tap(featureMask);
          await tester.pumpAndSettle();
          expect(find.text('Feature B influences missingness'), findsOneWidget);
          expect(tester.takeException(), isNull);

          final missingSlider = find.descendant(
            of: find.byType(SimSlider).first,
            matching: find.byType(Slider),
          );
          await tester.ensureVisible(missingSlider);
          await tester.drag(missingSlider, const Offset(100, 0));
          await tester.pumpAndSettle();
          expect(find.text('32 / 72'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
