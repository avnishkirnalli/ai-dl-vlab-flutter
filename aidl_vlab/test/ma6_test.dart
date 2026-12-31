import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ma/ma_6_math.dart';
import 'package:aidl_vlab/experiments/ma/ma_6_sim.dart';
import 'package:aidl_vlab/experiments/ma/ma_6_singular_value_decomposition_and_matrix_calculus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MA-6 Computational Graph math parity', () {
    test('matches worked example (x=2, w=1.5, b=0.5, y=5)', () {
      final g = ma6Evaluate(x: 2.0, w: 1.5, b: 0.5, y: 5.0);
      expect(g.u, closeTo(3.0, 1e-9));
      expect(g.z, closeTo(3.5, 1e-9));
      expect(g.e, closeTo(-1.5, 1e-9));
      expect(g.loss, closeTo(2.25, 1e-9));
      expect(g.dLdL, 1.0);
      expect(g.dLde, closeTo(-3.0, 1e-9));
      expect(g.dLdz, closeTo(-3.0, 1e-9));
      expect(g.dLdu, closeTo(-3.0, 1e-9));
      expect(g.dLdb, closeTo(-3.0, 1e-9));
      expect(g.dLdw, closeTo(-6.0, 1e-9));
      expect(g.dLdx, closeTo(-4.5, 1e-9));

      final step = ma6GradientStep(graph: g, learningRate: 0.1);
      expect(step.w, closeTo(2.1, 1e-9));
      expect(step.b, closeTo(0.8, 1e-9));
      final after = ma6Evaluate(x: 2.0, w: step.w, b: step.b, y: 5.0);
      expect(after.z, closeTo(5.0, 1e-9));
      expect(after.loss, closeTo(0.0, 1e-9));
    });

    test('matches post-test Q9 (x=3, w=2, b=1, y=4, lr=0.1)', () {
      final g = ma6Evaluate(x: 3.0, w: 2.0, b: 1.0, y: 4.0);
      expect(g.dLdw, closeTo(18.0, 1e-9));
      final step = ma6GradientStep(graph: g, learningRate: 0.1);
      expect(step.w, closeTo(0.2, 1e-9));
    });
  });

  group('MA-6 experiment curriculum & unit wiring', () {
    test('has live simulation, 7 theory sections, 5 procedure, 5 preTest, 10 postTest, 4 references', () {
      expect(ma6Experiment.code, 'MA-6');
      expect(ma6Experiment.simStatus, SimStatus.live);
      expect(ma6Experiment.simulationBuilder, isNotNull);
      expect(ma6Experiment.theory.length, 7);
      expect(ma6Experiment.procedure.length, 5);
      expect(ma6Experiment.preTest.length, 5);
      expect(ma6Experiment.postTest.length, 10);
      expect(ma6Experiment.references.length, 4);
    });
  });

  group('MA-6 simulation widget & mobile layout', () {
    Future<void> pumpMa6(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Ma6Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpMa6(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Computational Graph'), findsOneWidget);
      expect(find.text('CHAIN RULE BREAKDOWN'), findsOneWidget);

      await tester.tap(find.text('1. Forward Only'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('CHAIN RULE BREAKDOWN'), findsNothing);

      await tester.ensureVisible(find.text('Apply 1 GD Step'));
      await tester.tap(find.text('Apply 1 GD Step'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Loss History'), findsOneWidget);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpMa6(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);
    });
  });
}
