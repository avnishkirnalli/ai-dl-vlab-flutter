import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/sc/sc_4_math.dart';
import 'package:aidl_vlab/experiments/sc/sc_4_neural_network_training_and_backpropagation.dart';
import 'package:aidl_vlab/experiments/sc/sc_4_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC-4 Backpropagation & RBF math parity', () {
    test('MLP backpropagation reduces squared-error loss steadily toward target', () {
      var w = sc4InitialWeights();
      final initial = sc4Forward(
        type: Sc4NetworkType.backpropagation,
        weights: w,
        inputs: sc4DefaultInputs,
        target: sc4DefaultTarget,
      );
      for (var i = 0; i < 40; i++) {
        final step = sc4TrainStep(
          type: Sc4NetworkType.backpropagation,
          weights: w,
          inputs: sc4DefaultInputs,
          target: sc4DefaultTarget,
          learningRate: 0.5,
        );
        w = step.weights;
      }
      final after = sc4Forward(
        type: Sc4NetworkType.backpropagation,
        weights: w,
        inputs: sc4DefaultInputs,
        target: sc4DefaultTarget,
      );
      expect(after.loss, lessThan(initial.loss));
      expect((after.output - sc4DefaultTarget).abs(), lessThan(0.15));
    });

    test('Gaussian RBF peaks at 1.0 at center and trains output weights only', () {
      expect(sc4Rbf(const [0.8, 0.6], const [0.8, 0.6]), closeTo(1.0, 1e-12));
      expect(sc4Rbf(const [0.0, 0.0], const [1.0, 1.0]), lessThan(0.2));

      final w0 = sc4InitialWeights();
      final step = sc4TrainStep(
        type: Sc4NetworkType.rbf,
        weights: w0,
        inputs: sc4DefaultInputs,
        target: sc4DefaultTarget,
        learningRate: 0.5,
      );
      expect(step.hiddenGradients, everyElement(0.0));
      expect(step.weights.inputToHidden[0][0], w0.inputToHidden[0][0]);
      expect(step.weights.hiddenToOutput[0], isNot(w0.hiddenToOutput[0]));
    });
  });

  group('SC-4 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(sc4Experiment.code, 'SC-4');
      expect(sc4Experiment.simStatus, SimStatus.live);
      expect(sc4Experiment.simulationBuilder, isNotNull);
      expect(sc4Experiment.theory.length, 4);
      expect(sc4Experiment.procedure.length, 5);
      expect(sc4Experiment.preTest.length, 5);
      expect(sc4Experiment.postTest.length, 10);
      expect(sc4Experiment.references.length, 3);
    });
  });

  group('SC-4 simulation widget & mobile layout', () {
    Future<void> pumpSc4(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(12),
              child: Sc4Simulation(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders and interacts cleanly at 320x568', (tester) async {
      await pumpSc4(tester, const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('2 → 3 → 1 MLP Diagram'), findsOneWidget);

      await tester.ensureVisible(find.text('Run 20'));
      await tester.tap(find.text('Run 20'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Training Loss (½e²)'), findsOneWidget);
    });

    testWidgets('renders and interacts cleanly at 412x915', (tester) async {
      await pumpSc4(tester, const Size(412, 915));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('RBF Network'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('2 → 3 → 1 Gaussian RBF Network'), findsOneWidget);
    });
  });
}
