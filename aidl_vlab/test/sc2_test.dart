import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/sc/sc_2_activation_function_explorer.dart';
import 'package:aidl_vlab/experiments/sc/sc_2_math.dart';
import 'package:aidl_vlab/experiments/sc/sc_2_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC-2 Activation Functions math parity', () {
    test('Step, Sigmoid, Tanh, ReLU, and Leaky ReLU values match analytically', () {
      expect(sc2Activate(Sc2Activation.step, -0.1), 0.0);
      expect(sc2Activate(Sc2Activation.step, 0.0), 1.0);
      expect(sc2Activate(Sc2Activation.sigmoid, 0.0), closeTo(0.5, 1e-12));
      expect(sc2Activate(Sc2Activation.tanh, 0.0), closeTo(0.0, 1e-12));
      expect(sc2Activate(Sc2Activation.relu, -3.5), 0.0);
      expect(sc2Activate(Sc2Activation.relu, 2.5), 2.5);
      expect(sc2Activate(Sc2Activation.leakyRelu, -4.0), closeTo(-0.04, 1e-12));
      expect(sc2Activate(Sc2Activation.leakyRelu, 4.0), 4.0);
    });

    test('Derivatives match analytical peak values and slopes', () {
      expect(sc2Derivative(Sc2Activation.step, 2.0), 0.0);
      expect(sc2Derivative(Sc2Activation.sigmoid, 0.0), closeTo(0.25, 1e-12));
      expect(sc2Derivative(Sc2Activation.tanh, 0.0), closeTo(1.0, 1e-12));
      expect(sc2Derivative(Sc2Activation.relu, -1.0), 0.0);
      expect(sc2Derivative(Sc2Activation.relu, 1.0), 1.0);
      expect(sc2Derivative(Sc2Activation.leakyRelu, -1.0), closeTo(0.01, 1e-12));
      expect(sc2Derivative(Sc2Activation.leakyRelu, 1.0), 1.0);
    });

    test('Softmax vector is shift-invariant and sums to 1', () {
      final p1 = sc2SoftmaxVector(const [2.0, 1.0, 0.1]);
      final p2 = sc2SoftmaxVector(const [1002.0, 1001.0, 1000.1]);
      expect(p1.fold<double>(0, (s, v) => s + v), closeTo(1.0, 1e-12));
      for (var i = 0; i < 3; i++) {
        expect(p1[i], closeTo(p2[i], 1e-12));
      }
      final eq = sc2SoftmaxVector(const [2.0, 2.0, 2.0]);
      for (final v in eq) {
        expect(v, closeTo(1 / 3, 1e-12));
      }
    });
  });

  group('SC-2 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(sc2Experiment.code, 'SC-2');
      expect(sc2Experiment.simStatus, SimStatus.live);
      expect(sc2Experiment.simulationBuilder, isNotNull);
      expect(sc2Experiment.theory.length, 4);
      expect(sc2Experiment.procedure.length, 5);
      expect(sc2Experiment.preTest.length, 5);
      expect(sc2Experiment.postTest.length, 10);
      expect(sc2Experiment.references.length, 3);
    });
  });

  group('SC-2 simulation widget & mobile layout', () {
    Future<void> pumpSc2(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Sc2Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSc2(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Sigmoid Curve f(x)'), findsOneWidget);

      await tester.tap(find.text('Softmax'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Softmax Probability Vector'), findsOneWidget);

      await tester.tap(find.text('Compare: Off'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSc2(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Show f(x)'));
      await tester.tap(find.text('Show f(x)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
