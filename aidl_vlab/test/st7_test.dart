import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_7_design_of_experiments.dart';
import 'package:aidl_vlab/experiments/st/st_7_math.dart';
import 'package:aidl_vlab/experiments/st/st_7_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-7 Design of Experiments math parity', () {
    test('factorialTerms generates ordered orthogonal terms for k=2,3,4', () {
      expect(st7FactorialTerms(const ['A', 'B']), ['A', 'B', 'AB']);
      expect(
        st7FactorialTerms(const ['A', 'B', 'C']),
        ['A', 'B', 'C', 'AB', 'AC', 'BC', 'ABC'],
      );
      expect(st7FactorialTerms(const ['A', 'B', 'C', 'D']).length, 15);
    });

    test('zero-noise 2^2 design recovers exact main and interaction effects', () {
      final config = St7DesignConfig(
        factors: st7InitialFactors.sublist(0, 2),
        replicates: 3,
        noiseSd: 0,
        seed: 2026,
        intercept: 50,
        effects: const {'A': 8, 'B': -4, 'AB': 6},
      );
      final runs = st7GenerateFactorialDesign(config);
      expect(runs.length, 12);

      final anova = st7AnalyzeFactorial(runs, const ['A', 'B'], 3);
      expect(anova.errorDf, 8);
      expect(anova.errorSS, closeTo(0, 1e-10));
      expect(anova.canTest, isFalse);

      final byTerm = {for (final r in anova.rows) r.term: r};
      expect(byTerm['A']!.effect, closeTo(8, 1e-10));
      expect(byTerm['B']!.effect, closeTo(-4, 1e-10));
      expect(byTerm['AB']!.effect, closeTo(6, 1e-10));

      final inter = st7AggregateInteraction(runs, 'A', 'B');
      expect(inter[0].high - inter[0].low, closeTo(2, 1e-10));
      expect(inter[1].high - inter[1].low, closeTo(14, 1e-10));
    });

    test('ANOVA SS identity holds and r=1 disables F-tests', () {
      final config = St7DesignConfig(
        factors: st7InitialFactors.sublist(0, 3),
        replicates: 3,
        noiseSd: 1.5,
        seed: 2026,
        intercept: 50,
        effects: st7DefaultEffects(const ['A', 'B', 'C']),
      );
      final runs = st7GenerateFactorialDesign(config);
      final anova = st7AnalyzeFactorial(runs, const ['A', 'B', 'C'], 3);
      expect(anova.totalSS, closeTo(anova.modelSS + anova.errorSS, 1e-8));
      expect(anova.totalDf, anova.modelDf + anova.errorDf);
      expect(anova.canTest, isTrue);

      final unreplicated = St7DesignConfig(
        factors: st7InitialFactors.sublist(0, 2),
        replicates: 1,
        noiseSd: 1.5,
        seed: 2026,
        intercept: 50,
        effects: const {'A': 8, 'B': -4, 'AB': 6},
      );
      final uRuns = st7GenerateFactorialDesign(unreplicated);
      final uAnova = st7AnalyzeFactorial(uRuns, const ['A', 'B'], 1);
      expect(uAnova.errorDf, 0);
      expect(uAnova.canTest, isFalse);
      expect(uAnova.rows.first.pValue, isNull);
    });

    test('fSurvivalProbability matches known F(1, 8) quantiles', () {
      expect(st7FSurvivalProbability(0, 1, 8), 1);
      expect(st7FSurvivalProbability(5.3177, 1, 8), closeTo(0.05, 5e-4));
      expect(st7FSurvivalProbability(11.2586, 1, 8), closeTo(0.01, 5e-4));
    });
  });

  group('ST-7 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(st7Experiment.code, 'ST-7');
      expect(st7Experiment.simStatus, SimStatus.live);
      expect(st7Experiment.simulationBuilder, isNotNull);
      expect(st7Experiment.theory.length, 4);
      expect(st7Experiment.procedure.length, 5);
      expect(st7Experiment.preTest.length, 5);
      expect(st7Experiment.postTest.length, 10);
      expect(st7Experiment.references.length, 3);
    });
  });

  group('ST-7 simulation widget & mobile layout', () {
    Future<void> pumpSt7(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: St7Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSt7(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Main-Effects Plot'), findsOneWidget);
      expect(find.text('Interaction Plot'), findsOneWidget);
      expect(find.text('ANOVA Table'), findsOneWidget);

      await tester.tap(find.text('3 factors (8)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('New Seed'));
      await tester.tap(find.text('New Seed'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSt7(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('4 factors (16)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
