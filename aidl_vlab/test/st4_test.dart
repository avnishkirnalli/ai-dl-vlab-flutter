import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_4_bootstrap_and_permutation_testing.dart';
import 'package:aidl_vlab/experiments/st/st_4_math.dart';
import 'package:aidl_vlab/experiments/st/st_4_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-4 resampling math parity', () {
    test('exact permutation on worked example gives 4 / 252', () {
      final p = st4Presets[0];
      expect(st4Combinations(10, 5), 252);
      expect(
        St4StatisticId.diffMeans.compute(p.groupA, p.groupB),
        closeTo(4.2, 1e-12),
      );
      final perm = st4RunPermutationTest(
        p.groupA,
        p.groupB,
        St4StatisticId.diffMeans,
        1000,
      );
      expect(perm.exactAvailable, isTrue);
      expect(perm.totalShuffles, 252);
      expect(perm.extremeCount, 4);
      expect(perm.pValue, closeTo(4 / 252, 1e-12));
    });

    test('Monte Carlo permutation uses Phipson-Smyth (b+1)/(M+1)', () {
      final clinical = st4Presets[1];
      expect(st4Combinations(16, 8), 12870);
      final perm = st4RunPermutationTest(
        clinical.groupA,
        clinical.groupB,
        St4StatisticId.diffMeans,
        500,
        rng: math.Random(42),
      );
      expect(perm.exactAvailable, isFalse);
      expect(perm.totalShuffles, 500);
      expect(perm.pValue, closeTo((perm.extremeCount + 1) / 501, 1e-12));
      expect(perm.pValue, greaterThan(0));
    });

    test('bootstrap produces valid sorted replicates and 95% CI', () {
      final p = st4Presets[0];
      final boot = st4RunBootstrap(
        p.groupA,
        p.groupB,
        St4StatisticId.diffMeans,
        1000,
        rng: math.Random(7),
      );
      expect(boot.resampleValues.length, 1000);
      expect(boot.observed, closeTo(4.2, 1e-12));
      expect(boot.bootstrapSE, greaterThan(0));
      expect(boot.ciLower, lessThanOrEqualTo(boot.observed));
      expect(boot.ciUpper, greaterThanOrEqualTo(boot.observed));
      expect(boot.ciUpper, greaterThan(boot.ciLower));
    });

    test('statistics (median, trimmed, ratio) and histogram', () {
      final a = [1.0, 2.0, 3.0, 4.0, 100.0];
      final b = [2.0, 3.0, 4.0, 5.0, 6.0];
      expect(St4StatisticId.diffMedians.compute(a, b), closeTo(1.0, 1e-12));
      expect(St4StatisticId.trimmedDiff.compute(a, b), closeTo(1.0, 1e-12));
      expect(
        St4StatisticId.ratioMeans.compute([2.0, 4.0], [6.0, 12.0]),
        closeTo(3.0, 1e-12),
      );
      final hist = st4BuildHistogram([1, 2, 2, 3, 4], numBins: 4);
      expect(hist.bins.length, 4);
      expect(hist.maxCount, 2);
    });
  });

  group('ST-4 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(st4Experiment.id, 10);
      expect(st4Experiment.code, 'ST-4');
      expect(st4Experiment.stage, StageId.st);
      expect(st4Experiment.simStatus, SimStatus.live);
      expect(st4Experiment.hasSimulation, isTrue);
      expect(st4Experiment.glossary.length, 4);
      expect(st4Experiment.theory.length, 4);
      expect(st4Experiment.procedure.length, 5);
      expect(st4Experiment.references, isNotEmpty);
      expect(st4Experiment.preTest.length, 5);
      expect(st4Experiment.postTest.length, 10);

      for (final q in [...st4Experiment.preTest, ...st4Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('ST-4 simulation widget & mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and interacts cleanly at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(12),
                  child: St4Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Resampling setup'), findsOneWidget);
          expect(find.text('Bootstrap distribution'), findsOneWidget);

          // Switch to Permutation Test (exact 252 splits)
          await tester.ensureVisible(find.text('Permutation Test'));
          await tester.tap(find.text('Permutation Test'));
          await tester.pumpAndSettle();
          expect(find.text('Exact (252 splits)'), findsOneWidget);
          expect(find.text('4/252'), findsOneWidget);

          // Switch to Clinical preset (Monte Carlo)
          await tester.ensureVisible(find.text('Clinical (8 vs 8)'));
          await tester.tap(find.text('Clinical (8 vs 8)'));
          await tester.pumpAndSettle();
          expect(find.text('Monte Carlo (M=1000)'), findsOneWidget);

          // Switch to Latency preset and Δ Median
          await tester.ensureVisible(find.text('Latency (10 vs 10)'));
          await tester.tap(find.text('Latency (10 vs 10)'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Δ Median'));
          await tester.tap(find.text('Δ Median'));
          await tester.pumpAndSettle();

          // Custom data validation
          await tester.ensureVisible(find.text('Edit custom data'));
          await tester.tap(find.text('Edit custom data'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'bad');
          await tester.ensureVisible(find.text('Apply data'));
          await tester.tap(find.text('Apply data'));
          await tester.pumpAndSettle();
          expect(
            find.text(
              'Enter at least 2 finite comma-separated numbers for both Group A and Group B.',
            ),
            findsOneWidget,
          );
        },
      );
    }
  });
}
