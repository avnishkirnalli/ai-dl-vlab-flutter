import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_3_hypothesis_testing_and_statistical_power.dart';
import 'package:aidl_vlab/experiments/st/st_3_math.dart';
import 'package:aidl_vlab/experiments/st/st_3_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-3 hypothesis testing math parity', () {
    test('erf, normalCdf, and twoSidedPValue match standard values', () {
      expect(st3Erf(0), closeTo(0.0, 1e-7));
      expect(st3NormalCdf(0), closeTo(0.5, 1e-7));
      expect(st3NormalCdf(1.96), closeTo(0.9750021, 1e-5));
      expect(st3TwoSidedPValue(0), closeTo(1.0, 1e-7));
      expect(st3TwoSidedPValue(1.96), closeTo(0.05, 5e-4));
      expect(st3TwoSidedPValue(2.0), closeTo(0.0455, 5e-4));
    });

    test('proportionZTest computes exact SE, z, p-value, and verdict', () {
      final res = st3ProportionZTest(60, 100, 0.05);
      expect(res.pHat, closeTo(0.60, 1e-12));
      expect(res.p0, closeTo(0.50, 1e-12));
      expect(res.expected, 50);
      expect(res.se, closeTo(0.05, 1e-12));
      expect(res.z, closeTo(2.0, 1e-12));
      expect(res.pValue, closeTo(0.0455, 5e-4));
      expect(res.doubt, isTrue);

      final strict = st3ProportionZTest(60, 100, 0.01);
      expect(strict.doubt, isFalse);
    });

    test('makeTown, sampleIndices, and runStudies behave deterministically', () {
      final r1 = math.Random(42);
      final wrongTown = st3MakeTown(St3TownKind.wrong, r1.nextDouble);
      expect(wrongTown.length, 400);
      expect(wrongTown.where((p) => p == St3Preference.tea).length, 260);

      final rightTown = st3MakeTown(St3TownKind.right, r1.nextDouble);
      expect(rightTown.length, 400);
      expect(rightTown.where((p) => p == St3Preference.tea).length, 200);

      final idx = st3SampleIndices(400, 50, r1.nextDouble);
      expect(idx.length, 50);
      expect(idx.toSet().length, 50);

      final studies = st3RunStudies(
        St3TownKind.wrong,
        100,
        0.05,
        math.Random(7).nextDouble,
      );
      expect(studies.length, 100);
      final power = studies.where((d) => d).length;
      expect(power, greaterThan(60));
    });

    test('surprise meter, outcomes, and formatting helpers', () {
      expect(st3SurpriseFill(1.0), closeTo(0.0, 1e-12));
      expect(st3SurpriseFill(0.001), closeTo(1.0, 1e-12));
      expect(st3SurpriseFill(0.0), 1.0);
      expect(st3StrictnessMark(0.10), closeTo(1 / 3, 1e-12));
      expect(st3StrictnessMark(0.01), closeTo(2 / 3, 1e-12));
      expect(st3SurpriseWord(0.1), 'Not surprising');
      expect(st3SurpriseWord(0.25), 'A bit surprising');
      expect(st3SurpriseWord(0.5), 'Quite surprising');
      expect(st3SurpriseWord(0.8), 'Very surprising');

      expect(
        st3OutcomeOf(claimTrue: true, doubt: true),
        St3Outcome.falseAlarm,
      );
      expect(
        st3OutcomeOf(claimTrue: true, doubt: false),
        St3Outcome.correctKeep,
      );
      expect(
        st3OutcomeOf(claimTrue: false, doubt: true),
        St3Outcome.correctCatch,
      );
      expect(
        st3OutcomeOf(claimTrue: false, doubt: false),
        St3Outcome.missedMistake,
      );

      expect(st3FormatFixed(-0.0, 2), '0.00');
      expect(st3FormatFixed(-1.25, 2), '\u22121.25');
      expect(st3FormatPercent(0.0897), '9');
      expect(st3FormatPercent(0.0253), '2.5');
      expect(st3FormatPercent(0.0005), 'less than 0.1');
      expect(st3FormatPercent(0.0), '0');
    });
  });

  group('ST-3 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(st3Experiment.id, 9);
      expect(st3Experiment.code, 'ST-3');
      expect(st3Experiment.stage, StageId.st);
      expect(st3Experiment.simStatus, SimStatus.live);
      expect(st3Experiment.hasSimulation, isTrue);
      expect(st3Experiment.glossary.length, 4);
      expect(st3Experiment.theory.length, 4);
      expect(st3Experiment.procedure.length, 5);
      expect(st3Experiment.references, isNotEmpty);
      expect(st3Experiment.preTest.length, 5);
      expect(st3Experiment.postTest.length, 10);

      for (final q in [...st3Experiment.preTest, ...st3Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('ST-3 simulation widget & mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and completes 5-step flow at ${size.width.toInt()}x${size.height.toInt()}',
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
                  child: St3Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Step 1: The claim'), findsOneWidget);
          expect(find.text('Town (400 people)'), findsOneWidget);

          // Step 1 -> Step 2
          await tester.ensureVisible(find.text('Let\'s test it'));
          await tester.tap(find.text('Let\'s test it'));
          await tester.pumpAndSettle();
          expect(find.text('Step 2: Take a sample'), findsOneWidget);

          // Ask sample and let timer finish
          await tester.ensureVisible(find.text('Ask them'));
          await tester.tap(find.text('Ask them'));
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();

          // Step 2 -> Step 3
          await tester.ensureVisible(find.text('Next: make your call'));
          await tester.tap(find.text('Next: make your call'));
          await tester.pumpAndSettle();
          expect(find.text('Step 3: Make your call'), findsOneWidget);

          // Make call & check
          await tester.ensureVisible(find.text('I doubt the claim'));
          await tester.tap(find.text('I doubt the claim'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Check my call'));
          await tester.tap(find.text('Check my call'));
          await tester.pumpAndSettle();
          expect(find.text('Show the maths'), findsOneWidget);

          // Expand maths
          await tester.ensureVisible(find.text('Show the maths'));
          await tester.tap(find.text('Show the maths'));
          await tester.pumpAndSettle();
          expect(find.text('z-statistic'), findsOneWidget);

          // Step 3 -> Step 4
          await tester.ensureVisible(find.text('Show the real town'));
          await tester.tap(find.text('Show the real town'));
          await tester.pumpAndSettle();
          expect(find.text('Step 4: Reveal the truth'), findsOneWidget);
          expect(find.text('Truth revealed'), findsOneWidget);

          // Step 4 -> Step 5 and run 100 studies
          await tester.ensureVisible(find.text('Next: repeat it 100 times'));
          await tester.tap(find.text('Next: repeat it 100 times'));
          await tester.pumpAndSettle();
          expect(find.text('Step 5: Repeat it 100 times'), findsOneWidget);

          await tester.ensureVisible(find.text('Run 100 studies'));
          await tester.tap(find.text('Run 100 studies'));
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();
          expect(find.text('Run again'), findsOneWidget);
        },
      );
    }
  });
}
