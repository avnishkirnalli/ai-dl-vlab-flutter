import 'package:aidl_vlab/experiments/ma/ma_5_convex_and_non_convex_optimization.dart';
import 'package:aidl_vlab/experiments/ma/ma_5_math.dart';
import 'package:aidl_vlab/experiments/ma/ma_5_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MA-5 optimization math parity', () {
    test('GD, Momentum, and Adam converge on convex bowl', () {
      final bowl = ma5Landscapes[LandscapeId.bowl]!;
      const start = Point2(3, 2);

      final gd = optimise2D(
        bowl,
        start,
        OptimizerId.gd,
        learningRate: 0.08,
        maxIterations: 250,
      );
      expect(gd.status, OptimizerStatus.converged);
      expect(gd.points[1].x, closeTo(2.76, 1e-6));
      expect(gd.points[1].y, closeTo(1.84, 1e-6));
      expect(gd.points.last.loss, lessThan(1e-6));

      final mom = optimise2D(
        bowl,
        start,
        OptimizerId.momentum,
        learningRate: 0.08,
        maxIterations: 250,
      );
      expect(mom.status, OptimizerStatus.converged);

      final adam = optimise2D(
        bowl,
        start,
        OptimizerId.adam,
        learningRate: 0.1,
        maxIterations: 400,
      );
      expect(adam.points.last.loss, lessThan(0.01));
    });

    test('Saddle stationary point, Rosenbrock, Rastrigin multi-start, divergence', () {
      final saddle = ma5Landscapes[LandscapeId.saddle]!;
      final atOrigin = optimise2D(
        saddle,
        const Point2(0, 0),
        OptimizerId.gd,
        learningRate: 0.05,
        maxIterations: 50,
      );
      expect(atOrigin.status, OptimizerStatus.stationaryPoint);

      final rastrigin = ma5Landscapes[LandscapeId.rastrigin]!;
      final starts = comparisonStarts(LandscapeId.rastrigin, const Point2(3, 2));
      expect(starts.length, 5);
      final runs = starts
          .map(
            (s) => optimise2D(
              rastrigin,
              s,
              OptimizerId.gd,
              learningRate: 0.01,
              maxIterations: 150,
            ),
          )
          .toList();
      expect(runs.every((r) => r.points.isNotEmpty), isTrue);

      final div = optimise2D(
        ma5Landscapes[LandscapeId.rosenbrock]!,
        const Point2(-1.5, 1.5),
        OptimizerId.gd,
        learningRate: 0.5,
        maxIterations: 50,
      );
      expect(div.status, OptimizerStatus.diverged);
    });
  });

  group('MA-5 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ma5Experiment.hasSimulation, isTrue);
      expect(ma5Experiment.theory, isNotEmpty);
      expect(ma5Experiment.procedure, isNotEmpty);
      expect(ma5Experiment.references, isNotEmpty);
      expect(ma5Experiment.preTest.length, 5);
      expect(ma5Experiment.postTest.length, 10);

      for (final q in [...ma5Experiment.preTest, ...ma5Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('MA-5 simulation widget & mobile layout', () {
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
                  child: Ma5Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Objective Function'), findsOneWidget);

          // Step forward once (GD on bowl from (3, 2), lr=0.08 -> (2.76, 1.84))
          await tester.ensureVisible(find.text('Step'));
          await tester.tap(find.text('Step'));
          await tester.pumpAndSettle();
          expect(find.text('2.76'), findsWidgets);

          // Switch to Adam
          await tester.ensureVisible(find.text('Adam'));
          await tester.tap(find.text('Adam'));
          await tester.pumpAndSettle();
          expect(find.text('beta1'), findsOneWidget);

          // Toggle Compare 5 starting points
          await tester.ensureVisible(find.text('Compare 5 starting points'));
          await tester.tap(find.text('Compare 5 starting points'));
          await tester.pumpAndSettle();
          expect(find.text('5-Start Comparison'), findsOneWidget);
        },
      );
    }
  });
}
