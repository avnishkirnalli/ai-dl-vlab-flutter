import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/st/st_5_bayesian_inference_simulator.dart';
import 'package:aidl_vlab/experiments/st/st_5_math.dart';
import 'package:aidl_vlab/experiments/st/st_5_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ST-5 Beta-Binomial math parity', () {
    test('betaPdf, betaCdf, and inverseBetaCdf match analytical Beta(1,1) and Beta(2,2)', () {
      expect(st5BetaPdf(0.5, 1, 1), closeTo(1.0, 1e-12));
      expect(st5BetaPdf(0.0, 0.5, 0.5), double.infinity);
      expect(st5BetaPdf(0.5, 2, 2), closeTo(1.5, 1e-12));
      expect(st5BetaCdf(0.25, 1, 1), closeTo(0.25, 1e-12));
      expect(st5BetaCdf(0.5, 2, 2), closeTo(0.5, 1e-12));
      expect(st5InverseBetaCdf(0.025, 1, 1), closeTo(0.025, 1e-10));
      expect(st5InverseBetaCdf(0.975, 1, 1), closeTo(0.975, 1e-10));
    });

    test('posteriorSummary computes exact mean, priorShare, and credible interval', () {
      final flat = st5PosteriorSummary(1, 1, 7, 3);
      expect(flat.posteriorAlpha, 8);
      expect(flat.posteriorBeta, 4);
      expect(flat.n, 10);
      expect(flat.mean, closeTo(8 / 12, 1e-12));
      expect(flat.priorShare, closeTo(2 / 12, 1e-12));
      expect(flat.lower, lessThan(flat.mean));
      expect(flat.upper, greaterThan(flat.mean));
      expect(st5BetaCdf(flat.lower, 8, 4), closeTo(0.025, 1e-6));
      expect(st5BetaCdf(flat.upper, 8, 4), closeTo(0.975, 1e-6));

      final strong = st5PosteriorSummary(20, 20, 7, 3);
      expect(strong.mean, closeTo(27 / 50, 1e-12));
      expect(strong.priorShare, closeTo(0.8, 1e-12));
      expect(st5IncrementCount(100), 100);
    });
  });

  group('ST-5 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(st5Experiment.id, 11);
      expect(st5Experiment.code, 'ST-5');
      expect(st5Experiment.stage, StageId.st);
      expect(st5Experiment.simStatus, SimStatus.live);
      expect(st5Experiment.hasSimulation, isTrue);
      expect(st5Experiment.glossary.length, 4);
      expect(st5Experiment.theory.length, 4);
      expect(st5Experiment.procedure.length, 5);
      expect(st5Experiment.references, isNotEmpty);
      expect(st5Experiment.preTest.length, 5);
      expect(st5Experiment.postTest.length, 10);

      for (final q in [...st5Experiment.preTest, ...st5Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('ST-5 simulation widget & mobile layout', () {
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
                  child: St5Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Beta(8, 4)'), findsOneWidget);
          expect(find.text('Posterior summary'), findsOneWidget);

          // Select Strong (20, 20)
          await tester.ensureVisible(find.text('Strong (20, 20)'));
          await tester.tap(find.text('Strong (20, 20)'));
          await tester.pumpAndSettle();
          expect(find.text('Beta(27, 23)'), findsOneWidget);

          // Tap +1 Head and +1 Tail
          await tester.ensureVisible(find.text('+1 Head'));
          await tester.tap(find.text('+1 Head'));
          await tester.pumpAndSettle();
          expect(find.text('Beta(28, 23)'), findsOneWidget);

          await tester.ensureVisible(find.text('+1 Tail'));
          await tester.tap(find.text('+1 Tail'));
          await tester.pumpAndSettle();
          expect(find.text('Beta(28, 24)'), findsOneWidget);

          // Reset
          await tester.ensureVisible(find.text('Reset'));
          await tester.tap(find.text('Reset'));
          await tester.pumpAndSettle();
          expect(find.text('Beta(8, 4)'), findsOneWidget);
        },
      );
    }
  });
}
