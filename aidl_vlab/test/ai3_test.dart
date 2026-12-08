import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_3_fuzzy_logic_simulator.dart';
import 'package:aidl_vlab/experiments/ai/ai_3_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_3_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-3 Mamdani fuzzy math parity', () {
    test('evaluates default controller at 15, 20, and 40 C accurately', () {
      final cfg = defaultFuzzyController();

      final r15 = inferFuzzy(15, cfg);
      expect(r15.degrees['cold'], closeTo(0.25, 1e-9));
      expect(r15.degrees['warm'], closeTo(0.50, 1e-9));
      expect(r15.degrees['hot'], closeTo(0.0, 1e-9));
      expect(r15.firing[0].strength, closeTo(0.25, 1e-9));
      expect(r15.firing[1].strength, closeTo(0.50, 1e-9));
      expect(r15.firing[2].strength, closeTo(0.0, 1e-9));
      expect(r15.hasOutput, isTrue);
      expect(r15.centroid!, inInclusiveRange(30.0, 45.0));

      final r20 = inferFuzzy(20, cfg);
      expect(r20.degrees['warm'], closeTo(1.0, 1e-9));
      expect(r20.centroid, closeTo(50.0, 1e-9));

      final r40 = inferFuzzy(40, cfg);
      expect(r40.degrees['hot'], closeTo(1.0, 1e-9));
      expect(r40.centroid, closeTo(50.0 + 100.0 / 3.0, 1e-9));
    });

    test('supports trapezoidal shapes, AND/OR/NOT, and empty-area undefined', () {
      final trap = const FuzzyShape(
        kind: FuzzyShapeKind.trapezoid,
        points: [10, 15, 25, 30],
      );
      expect(fuzzyMembership(10, trap), closeTo(0.0, 1e-9));
      expect(fuzzyMembership(15, trap), closeTo(1.0, 1e-9));
      expect(fuzzyMembership(20, trap), closeTo(1.0, 1e-9));
      expect(fuzzyMembership(27.5, trap), closeTo(0.5, 1e-9));

      final base = defaultFuzzyController();
      final compound = base.copyWith(
        rules: const [
          FuzzyRule(
            id: 1,
            when: [
              FuzzyPredicate(term: 'cold', negated: true),
              FuzzyPredicate(term: 'warm'),
            ],
            join: FuzzyJoin.and,
            then: 'medium',
          ),
          FuzzyRule(
            id: 2,
            when: [
              FuzzyPredicate(term: 'cold'),
              FuzzyPredicate(term: 'warm'),
            ],
            join: FuzzyJoin.or,
            then: 'low',
          ),
        ],
      );
      final res = inferFuzzy(15, compound);
      // NOT Cold = 0.75, Warm = 0.50 -> AND = 0.50; Cold OR Warm = 0.50
      expect(res.firing[0].strength, closeTo(0.50, 1e-9));
      expect(res.firing[1].strength, closeTo(0.50, 1e-9));

      final noRules = base.copyWith(rules: const []);
      final emptyRes = inferFuzzy(15, noRules);
      expect(emptyRes.hasOutput, isFalse);
      expect(emptyRes.centroid, isNull);
    });

    test('validates temperature bounds and shape breakpoints', () {
      final cfg = defaultFuzzyController();
      expect(
        () => inferFuzzy(-1, cfg),
        throwsA(isA<FuzzyValidationException>()),
      );
      expect(
        () => inferFuzzy(45, cfg),
        throwsA(isA<FuzzyValidationException>()),
      );
      expect(
        () => validateFuzzyShape(
          const FuzzyShape(kind: FuzzyShapeKind.triangle, points: [20, 10, 30]),
          temperatureRange,
        ),
        throwsA(isA<FuzzyValidationException>()),
      );
      expect(
        () => validateFuzzyShape(
          const FuzzyShape(kind: FuzzyShapeKind.triangle, points: [10, 10, 10]),
          temperatureRange,
        ),
        throwsA(isA<FuzzyValidationException>()),
      );
    });
  });

  group('AI-3 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ai3Experiment.simStatus, SimStatus.live);
      expect(ai3Experiment.hasSimulation, isTrue);
      expect(ai3Experiment.theory, isNotEmpty);
      expect(ai3Experiment.procedure, isNotEmpty);
      expect(ai3Experiment.references, isNotEmpty);
      expect(ai3Experiment.preTest.length, 5);
      expect(ai3Experiment.postTest.length, 10);

      for (final q in [...ai3Experiment.preTest, ...ai3Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('AI-3 simulation widget & mobile layout', () {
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
                  child: Ai3Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Controller'), findsOneWidget);
          expect(find.text('Temperature membership'), findsOneWidget);
          expect(find.text('Fan-speed output'), findsOneWidget);
          expect(find.text('Rule base'), findsOneWidget);

          // Record default observation and view settings
          await tester.ensureVisible(find.text('Record observation'));
          await tester.tap(find.text('Record observation'));
          await tester.pumpAndSettle();
          expect(find.text('View settings'), findsOneWidget);

          await tester.ensureVisible(find.text('View settings'));
          await tester.tap(find.text('View settings'));
          await tester.pumpAndSettle();
          expect(find.text('Hide settings'), findsOneWidget);

          // Expand temperature breakpoints and switch a shape to Trapezoid
          await tester.ensureVisible(find.text('Edit temperature breakpoints'));
          await tester.tap(find.text('Edit temperature breakpoints'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Trapezoid').first);
          await tester.tap(find.text('Trapezoid').first);
          await tester.pumpAndSettle();

          // Add rule and toggle NOT
          await tester.ensureVisible(find.text('Add rule'));
          await tester.tap(find.text('Add rule'));
          await tester.pumpAndSettle();
          expect(find.text('Rule 4'), findsOneWidget);

          await tester.ensureVisible(find.text('NOT').first);
          await tester.tap(find.text('NOT').first);
          await tester.pumpAndSettle();

          // Reset defaults
          await tester.ensureVisible(find.text('Reset defaults'));
          await tester.tap(find.text('Reset defaults'));
          await tester.pumpAndSettle();
          expect(find.text('Rule 4'), findsNothing);

          // Remove all 3 rules -> Undefined fan speed notice
          for (var k = 0; k < 3; k++) {
            await tester.ensureVisible(find.text('Remove').first);
            await tester.tap(find.text('Remove').first);
            await tester.pumpAndSettle();
          }
          expect(find.text('Undefined'), findsOneWidget);
          expect(
            find.text('No rule contributes output area. The centroid is undefined.'),
            findsOneWidget,
          );
        },
      );
    }
  });
}
