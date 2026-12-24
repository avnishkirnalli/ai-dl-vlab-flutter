import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_1_activation_function_explorer.dart';
import 'package:aidl_vlab/experiments/dl/dl_1_activation_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_1_activation_sim.dart';
import 'package:aidl_vlab/experiments/dl/dl_stage.dart';
import 'package:aidl_vlab/sims/sim_kit.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DL-1 activation math', () {
    test('matches activation values, derivatives, and depth gradient', () {
      expect(dl1ActivationValue(Dl1Activation.sigmoid, 0), 0.5);
      expect(dl1ActivationValue(Dl1Activation.tanh, 0), 0);
      expect(dl1ActivationValue(Dl1Activation.relu, -2), 0);
      expect(dl1ActivationValue(Dl1Activation.leakyRelu, -2), -0.02);
      expect(dl1ActivationValue(Dl1Activation.softmax, 0), 0.5);
      expect(dl1ActivationDerivative(Dl1Activation.sigmoid, 0), 0.25);
      expect(dl1ActivationDerivative(Dl1Activation.relu, 0), 0);
      expect(dl1ActivationDerivative(Dl1Activation.leakyRelu, -2), 0.01);
      expect(dl1ActivationValue(Dl1Activation.sigmoid, 1000), 1);
      expect(dl1GradientAfterLayers(0.25, 5), closeTo(0.0009765625, 1e-12));
      expect(dl1ActivationCurve(Dl1Activation.tanh), hasLength(81));
      expect(
        () => dl1ActivationValue(Dl1Activation.relu, double.nan),
        throwsArgumentError,
      );
      expect(
        () => dl1ActivationCurve(Dl1Activation.relu, samples: 1),
        throwsArgumentError,
      );
      expect(() => dl1GradientAfterLayers(1, -1), throwsArgumentError);
    });
  });

  group('DL-1 curriculum and wiring', () {
    test('provides the complete live experiment content', () {
      expect(dl1Experiment.code, 'DL-1');
      expect(dl1Experiment.title, 'Activation Function Explorer');
      expect(dl1Experiment.stage, StageId.dl);
      expect(dl1Experiment.simStatus, SimStatus.live);
      expect(dl1Experiment.simulationBuilder, isNotNull);
      expect(dl1Experiment.theory, hasLength(4));
      expect(dl1Experiment.procedure, hasLength(5));
      expect(dl1Experiment.preTest, hasLength(5));
      expect(dl1Experiment.postTest, hasLength(10));
      expect(dl1Experiment.references, hasLength(3));
    });

    test('DL module matches the website catalog names and order', () {
      expect(dlExperiments, hasLength(9));
      expect(dlExperiments.map((experiment) => experiment.code), [
        'DL-1',
        'DL-2',
        'DL-3',
        'DL-4',
        'DL-5',
        'DL-6',
        'DL-7',
        'DL-8',
        'DL-9',
      ]);
      expect(dlExperiments.map((experiment) => experiment.title), [
        'Activation Function Explorer',
        'Neural Network Training and Backpropagation',
        'Optimizers and Learning Rate Comparison',
        'Overfitting and Regularization',
        'CNN Feature Map Visualization',
        'Attention Mechanism Visualizer',
        'CNN Image Classification',
        'Inception-ResNet Feature Visualization',
        'Transformer Attention Mechanism Visualizer',
      ]);
      expect(
        dlExperiments.every(
          (experiment) => experiment.simulationBuilder != null,
        ),
        isTrue,
      );
    });
  });

  group('DL-1 activation simulation layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets('renders and responds at ${size.width}x${size.height}', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(child: Dl1ActivationSimulation()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Activation Function Explorer'), findsOneWidget);
        expect(find.text('After 5 layers'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final tanhChip = find.byKey(const ValueKey('dl1-activation-tanh'));
        await tester.ensureVisible(tanhChip);
        await tester.tap(tanhChip);
        await tester.pumpAndSettle();
        expect(find.text('Tanh output and derivative'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final inputSlider = find.descendant(
          of: find.byType(SimSlider).first,
          matching: find.byType(Slider),
        );
        await tester.ensureVisible(inputSlider);
        await tester.drag(inputSlider, const Offset(30, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
