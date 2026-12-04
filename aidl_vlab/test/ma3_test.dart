import 'package:aidl_vlab/experiments/ma/ma_3_calculus_and_gradient_descent.dart';
import 'package:aidl_vlab/experiments/ma/ma_3_math.dart';
import 'package:aidl_vlab/experiments/ma/ma_3_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MA-3 gradient descent math parity', () {
    test('local trap vs global minimum vs momentum escape vs divergence', () {
      final trap = runGradientDescent(1.0, 0.1, 0.0, maxIter: 35);
      expect(trap.status, GdStatus.convergedLocal);
      expect(trap.steps.last.x, closeTo(1.332, 0.02));

      final global = runGradientDescent(-0.5, 0.1, 0.0, maxIter: 35);
      expect(global.status, GdStatus.convergedGlobal);
      expect(global.steps.last.x, closeTo(-1.484, 0.02));

      final mom = runGradientDescent(2.0, 0.18, 0.85, maxIter: 80);
      expect(mom.status, GdStatus.convergedGlobal);
      expect(mom.steps.last.x, closeTo(-1.484, 0.05));

      final osc = runGradientDescent(1.0, 0.72, 0.0, maxIter: 25);
      expect(osc.status, GdStatus.oscillating);

      final div = runGradientDescent(1.0, 1.2, 0.0, maxIter: 25);
      expect(div.status, GdStatus.diverged);

      final peak = runGradientDescent(0.152, 0.1, 0.0, maxIter: 30);
      expect(peak.steps.first.dfx.abs(), lessThan(0.005));
      expect((peak.steps[1].x - 0.152).abs(), lessThan(0.001));
    });
  });

  group('MA-3 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ma3Experiment.hasSimulation, isTrue);
      expect(ma3Experiment.theory, isNotEmpty);
      expect(ma3Experiment.procedure, isNotEmpty);
      expect(ma3Experiment.references, isNotEmpty);
      expect(ma3Experiment.preTest.length, 5);
      expect(ma3Experiment.postTest.length, 10);

      for (final q in [...ma3Experiment.preTest, ...ma3Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('MA-3 simulation widget & mobile layout', () {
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
                  child: Ma3Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Current Iterate State (Step 0)'), findsOneWidget);

          // Step forward once (x0=1.0, lr=0.1 -> x1=1.07)
          await tester.ensureVisible(find.text('Step'));
          await tester.tap(find.text('Step'));
          await tester.pumpAndSettle();
          expect(find.text('Current Iterate State (Step 1)'), findsOneWidget);
          expect(find.text('1.0700'), findsWidgets);

          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
