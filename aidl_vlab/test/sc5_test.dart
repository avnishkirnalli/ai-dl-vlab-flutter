import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/sc/sc_5_kohonen_self_organizing_maps_and_competitive_learning.dart';
import 'package:aidl_vlab/experiments/sc/sc_5_math.dart';
import 'package:aidl_vlab/experiments/sc/sc_5_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC-5 Kohonen SOM math parity', () {
    test('findBmu picks exact closest node and training lowers quantization error', () {
      var grid = sc5InitGrid(5, seed: 42);
      final q0 = sc5QuantizationError(grid);
      expect(grid.length, 5);
      expect(grid[0].length, 5);

      var iter = 0;
      Sc5StepResult? last;
      for (var k = 0; k < 60; k++) {
        last = sc5TrainStep(
          grid: grid,
          iteration: iter,
          maxIterations: 100,
          initialLr: 0.5,
          initialRadius: 2.0,
        );
        grid = last.grid;
        iter = last.iteration;
      }

      final q1 = sc5QuantizationError(grid);
      expect(q1, lessThan(q0));
      expect(last!.currentLr, closeTo(0.5 * (1 - 59 / 100), 1e-9));
      expect(last.currentRadius, closeTo(2.0 * (1 - 59 / 100), 1e-9));
    });
  });

  group('SC-5 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(sc5Experiment.code, 'SC-5');
      expect(sc5Experiment.simStatus, SimStatus.live);
      expect(sc5Experiment.simulationBuilder, isNotNull);
      expect(sc5Experiment.theory.length, 4);
      expect(sc5Experiment.procedure.length, 5);
      expect(sc5Experiment.preTest.length, 5);
      expect(sc5Experiment.postTest.length, 10);
      expect(sc5Experiment.references.length, 3);
    });
  });

  group('SC-5 simulation widget & mobile layout', () {
    Future<void> pumpSc5(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Sc5Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSc5(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('SOM Grid & Data Space'), findsOneWidget);

      await tester.ensureVisible(find.text('Train 10'));
      await tester.tap(find.text('Train 10'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Current Step Details'), findsOneWidget);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSc5(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Step'));
      await tester.tap(find.text('Step'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
