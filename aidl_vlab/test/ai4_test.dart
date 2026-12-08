import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_4_genetic_algorithm_and_traveling_salesperson_problem.dart';
import 'package:aidl_vlab/experiments/ai/ai_4_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_4_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-4 GA & TSP math parity', () {
    test('Mulberry32 seededRandom matches JS reference values bit-for-bit', () {
      final rng = seededRandom(42);
      expect(rng(), closeTo(0.6011037519201636, 1e-15));
      expect(rng(), closeTo(0.44829055899754167, 1e-15));
      expect(rng(), closeTo(0.8524657934904099, 1e-15));
    });

    test('orderCrossover, swapMutation, and rouletteProbabilities', () {
      expect(
        orderCrossover([0, 1, 2, 3, 4], [0, 4, 1, 2, 3], 1, 3),
        [4, 1, 2, 3, 0],
      );
      expect(swapMutation([0, 1, 2, 3, 4], 1, 4), [0, 4, 2, 3, 1]);

      final probs = rouletteProbabilities([1.0, 2.0, 3.0]);
      expect(probs.fold(0.0, (a, b) => a + b), closeTo(1.0, 1e-12));
      expect(probs[2], closeTo(0.5, 1e-12));
    });

    test('evolves shorter tours reproducibly with tournament and roulette', () {
      final cities = generateCities(20, 42);
      expect(cities.length, 20);

      final evo1 = GaEvolution(cities, const GaConfig(generations: 60));
      final evo2 = GaEvolution(cities, const GaConfig(generations: 60));
      while (!evo1.done) {
        evo1.advance();
        evo2.advance();
      }
      expect(
        evo1.current.bestSoFar.length,
        lessThan(evo1.initial.bestSoFar.length),
      );
      expect(evo1.current.bestSoFar.length, evo2.current.bestSoFar.length);
      expect(evo1.current.bestSoFar.tour, evo2.current.bestSoFar.tour);

      final roulette = GaEvolution(
        cities,
        const GaConfig(
          selection: GaSelection.roulette,
          generations: 40,
          population: 60,
        ),
      );
      while (!roulette.done) {
        roulette.advance();
      }
      expect(
        roulette.current.bestSoFar.length,
        lessThanOrEqualTo(roulette.initial.bestSoFar.length),
      );
    });

    test('validates city counts, coinciding cities, and GA config bounds', () {
      expect(
        () => generateCities(2, 42),
        throwsA(isA<GaValidationException>()),
      );
      expect(
        () => distanceMatrix(const [
          City(id: 1, x: 10, y: 10),
          City(id: 2, x: 10, y: 10),
          City(id: 3, x: 10, y: 10),
        ]),
        throwsA(isA<GaValidationException>()),
      );
      expect(
        () => validateGaConfig(const GaConfig(population: 10, elites: 10)),
        throwsA(isA<GaValidationException>()),
      );
      expect(
        () => validateGaConfig(const GaConfig(crossover: 1.2)),
        throwsA(isA<GaValidationException>()),
      );
    });
  });

  group('AI-4 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ai4Experiment.simStatus, SimStatus.live);
      expect(ai4Experiment.hasSimulation, isTrue);
      expect(ai4Experiment.theory, isNotEmpty);
      expect(ai4Experiment.procedure, isNotEmpty);
      expect(ai4Experiment.references, isNotEmpty);
      expect(ai4Experiment.preTest.length, 5);
      expect(ai4Experiment.postTest.length, 10);

      for (final q in [...ai4Experiment.preTest, ...ai4Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('AI-4 simulation widget & mobile layout', () {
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
                  child: Ai4Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('City generation'), findsOneWidget);
          expect(find.text('Evolution settings'), findsOneWidget);
          expect(find.text('Best tour'), findsOneWidget);
          expect(find.text('Fitness history'), findsOneWidget);
          expect(find.text('Compare settings'), findsNWidgets(2));
          expect(find.text('Ready'), findsOneWidget);

          // Step one generation
          await tester.ensureVisible(find.text('Next generation'));
          await tester.tap(find.text('Next generation'));
          await tester.pumpAndSettle();
          expect(find.text('Paused'), findsOneWidget);

          // Record observation
          await tester.ensureVisible(find.text('Record observation'));
          await tester.tap(find.text('Record observation'));
          await tester.pumpAndSettle();
          expect(find.text('Clear observations'), findsOneWidget);

          // Reduce population & generations for fast comparison test, save baseline, switch to Roulette
          final popField = find.widgetWithText(TextField, 'Population size');
          await tester.ensureVisible(popField);
          await tester.enterText(popField, '20');
          final genField = find.widgetWithText(TextField, 'Generations');
          await tester.ensureVisible(genField);
          await tester.enterText(genField, '5');
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Save baseline'));
          await tester.tap(find.text('Save baseline'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Roulette wheel'));
          await tester.tap(find.text('Roulette wheel'));
          await tester.pumpAndSettle();

          await tester.ensureVisible(find.text('Compare settings').last);
          await tester.tap(find.text('Compare settings').last);
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pumpAndSettle();
          expect(find.text('Mean'), findsOneWidget);

          // Invalid city count validation
          final cityCountField = find.widgetWithText(TextField, 'City count');
          await tester.ensureVisible(cityCountField);
          await tester.enterText(cityCountField, '1');
          await tester.ensureVisible(find.text('Generate cities'));
          await tester.tap(find.text('Generate cities'));
          await tester.pumpAndSettle();
          expect(
            find.text('City count must be an integer from 3 to 100.'),
            findsOneWidget,
          );
        },
      );
    }
  });
}
