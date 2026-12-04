import 'package:aidl_vlab/experiments/ma/ma_2_math.dart';
import 'package:aidl_vlab/experiments/ma/ma_2_numerical_methods_bisection_and_newton_raphson.dart';
import 'package:aidl_vlab/experiments/ma/ma_2_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MA-2 numerical methods parity', () {
    test('sqrt2: Newton converges quadratically vs Bisection linearly', () {
      final p = ma2Presets.firstWhere((e) => e.id == 'sqrt2');
      final b = bisection(p, p.a, p.b, 1e-6);
      final n = newton(p, p.x0, 1e-6);

      expect(b.status, RootStatus.converged);
      expect(n.status, RootStatus.converged);
      expect(n.steps.length, lessThan(b.steps.length));
      expect(n.steps.last.x, closeTo(p.root, 1e-6));
      expect(b.steps.last.c, closeTo(p.root, 1e-6));
    });

    test('failure modes: cycle, zero-derivative, no-bracket, repeated', () {
      final cycle = ma2Presets.firstWhere((e) => e.id == 'cycle');
      expect(newton(cycle, cycle.x0, 1e-6).status, RootStatus.cycle);
      expect(
        bisection(cycle, cycle.a, cycle.b, 1e-6).status,
        RootStatus.converged,
      );

      final zero = ma2Presets.firstWhere((e) => e.id == 'zero');
      expect(newton(zero, zero.x0, 1e-6).status, RootStatus.zeroDerivative);

      final rep = ma2Presets.firstWhere((e) => e.id == 'repeated');
      expect(bisection(rep, rep.a, rep.b, 1e-6).status, RootStatus.noBracket);
      expect(newton(rep, rep.x0, 1e-6).status, RootStatus.converged);
    });
  });

  group('MA-2 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ma2Experiment.hasSimulation, isTrue);
      expect(ma2Experiment.theory, isNotEmpty);
      expect(ma2Experiment.procedure, isNotEmpty);
      expect(ma2Experiment.references, isNotEmpty);
      expect(ma2Experiment.preTest.length, 5);
      expect(ma2Experiment.postTest.length, 10);

      for (final q in [...ma2Experiment.preTest, ...ma2Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('MA-2 simulation widget & mobile layout', () {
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
                  child: Ma2Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Bisection Readout'), findsOneWidget);
          expect(find.text('Newton-Raphson Readout'), findsOneWidget);

          // Step forward once
          await tester.ensureVisible(find.text('Step'));
          await tester.tap(find.text('Step'));
          await tester.pumpAndSettle();
          expect(find.text('1.50000000'), findsWidgets);

          // Switch method filter to Newton-Raphson
          await tester.ensureVisible(find.text('Newton-Raphson'));
          await tester.tap(find.text('Newton-Raphson'));
          await tester.pumpAndSettle();
          expect(find.text('Bisection Readout'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
