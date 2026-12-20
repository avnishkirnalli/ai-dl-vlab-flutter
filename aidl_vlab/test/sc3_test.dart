import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/sc/sc_3_hebbian_learning_and_adaline_delta_rule.dart';
import 'package:aidl_vlab/experiments/sc/sc_3_math.dart';
import 'package:aidl_vlab/experiments/sc/sc_3_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC-3 Perceptron & ADALINE math parity', () {
    test('Perceptron converges to 0 misclassified on sc3Dataset', () {
      var w = List<double>.from(sc3InitialWeights);
      var mis = sc3CountMisclassified(sc3Dataset, w);
      for (var epoch = 0; epoch < 50 && mis > 0; epoch++) {
        final res = sc3TrainEpoch(
          algorithm: Sc3Algorithm.perceptron,
          data: sc3Dataset,
          weights: w,
          learningRate: 0.1,
        );
        w = res.weights;
        mis = res.misclassified;
      }
      expect(mis, 0);
    });

    test('ADALINE reduces total continuous error and separates dataset', () {
      var w = List<double>.from(sc3InitialWeights);
      double? firstErr;
      double lastErr = 0;
      int mis = sc3Dataset.length;
      for (var epoch = 0; epoch < 100; epoch++) {
        final res = sc3TrainEpoch(
          algorithm: Sc3Algorithm.adaline,
          data: sc3Dataset,
          weights: w,
          learningRate: 0.05,
        );
        firstErr ??= res.totalError;
        lastErr = res.totalError;
        w = res.weights;
        mis = res.misclassified;
      }
      expect(lastErr, lessThan(firstErr!));
      expect(mis, lessThanOrEqualTo(1));
    });

    test('decisionBoundary solves w1*x1 + w2*x2 + b = 0 and guards w2 = 0', () {
      expect(sc3DecisionBoundary(const [1.0, 0.0, -1.0]), isNull);
      final b = sc3DecisionBoundary(const [1.0, 2.0, -2.0])!;
      expect(b.x1Start, 0.0);
      expect(b.x2Start, closeTo(1.0, 1e-9));
      expect(b.x1End, 3.0);
      expect(b.x2End, closeTo(-0.5, 1e-9));
    });
  });

  group('SC-3 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(sc3Experiment.code, 'SC-3');
      expect(sc3Experiment.simStatus, SimStatus.live);
      expect(sc3Experiment.simulationBuilder, isNotNull);
      expect(sc3Experiment.theory.length, 4);
      expect(sc3Experiment.procedure.length, 5);
      expect(sc3Experiment.preTest.length, 5);
      expect(sc3Experiment.postTest.length, 10);
      expect(sc3Experiment.references.length, 3);
    });
  });

  group('SC-3 simulation widget & mobile layout', () {
    Future<void> pumpSc3(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Sc3Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSc3(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('2D Decision Boundary'), findsOneWidget);

      await tester.ensureVisible(find.text('Step Epoch'));
      await tester.tap(find.text('Step Epoch'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Epoch Total Error'), findsOneWidget);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSc3(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('ADALINE (Delta Rule)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
