import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/dl/dl_2_backpropagation_math.dart';
import 'package:aidl_vlab/experiments/dl/dl_2_backpropagation_sim.dart';
import 'package:aidl_vlab/experiments/dl/dl_2_neural_network_training_and_backpropagation.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DL-2 backpropagation math', () {
    test('forward pass and gradients match the seeded website network', () {
      final network = createDl2Network(2);
      final sample = dl2Datasets[Dl2Dataset.xor]!.first;
      final pass = dl2Forward(network, sample, Dl2Activation.sigmoid);

      expect(pass.hiddenInputs[0], closeTo(0.1, 1e-12));
      expect(pass.hiddenInputs[1], closeTo(0.06, 1e-12));
      expect(pass.hiddenOutputs[0], closeTo(0.5249791875, 1e-9));
      expect(pass.hiddenOutputs[1], closeTo(0.5149955016, 1e-9));
      expect(pass.output, closeTo(0.51993, 1e-5));

      final gradients = dl2Gradients(network, sample, Dl2Activation.sigmoid);
      expect(gradients.hiddenDeltas, hasLength(2));
      expect(gradients.outputWeightGradients, hasLength(2));
      expect(gradients.hiddenWeightGradients, hasLength(2));
      expect(gradients.outputDelta.isFinite, isTrue);
      expect(
        dl2Loss(network, dl2Datasets[Dl2Dataset.xor]!, Dl2Activation.sigmoid),
        greaterThan(0),
      );
    });

    test('training is deterministic, updates a copy, and validates bounds', () {
      final initial = createDl2Network(2);
      final data = dl2Datasets[Dl2Dataset.xor]!;
      final trained = trainDl2Epoch(initial, data, Dl2Activation.sigmoid, 0.5);
      final repeated = trainDl2Epoch(
        createDl2Network(2),
        data,
        Dl2Activation.sigmoid,
        0.5,
      );

      expect(initial.inputWeights, createDl2Network(2).inputWeights);
      expect(trained.inputWeights, repeated.inputWeights);
      expect(trained.outputWeights, repeated.outputWeights);
      expect(trained.outputBias, repeated.outputBias);
      expect(trained.outputBias, isNot(initial.outputBias));
      expect(() => createDl2Network(0), throwsArgumentError);
      expect(
        () => trainDl2Epoch(initial, data, Dl2Activation.relu, double.infinity),
        throwsArgumentError,
      );
      expect(
        () => dl2Loss(initial, const [], Dl2Activation.tanh),
        throwsArgumentError,
      );
    });
  });

  group('DL-2 curriculum and wiring', () {
    test('provides the complete live experiment content', () {
      expect(dl2Experiment.code, 'DL-2');
      expect(
        dl2Experiment.title,
        'Neural Network Training and Backpropagation',
      );
      expect(dl2Experiment.stage, StageId.dl);
      expect(dl2Experiment.simStatus, SimStatus.live);
      expect(dl2Experiment.simulationBuilder, isNotNull);
      expect(dl2Experiment.theory, hasLength(4));
      expect(dl2Experiment.procedure, hasLength(5));
      expect(dl2Experiment.preTest, hasLength(5));
      expect(dl2Experiment.postTest, hasLength(10));
      expect(dl2Experiment.references, hasLength(3));
    });
  });

  group('DL-2 training simulation layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets('trains and responds at ${size.width}x${size.height}', (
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
              body: SingleChildScrollView(
                child: Dl2BackpropagationSimulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Neural Network Training and Backpropagation'),
          findsOneWidget,
        );
        expect(find.text('Dataset predictions'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final activation = find.byKey(const ValueKey('dl2-activation-tanh'));
        await tester.ensureVisible(activation);
        await tester.tap(activation);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final trainButton = find.text('Train epoch');
        await tester.ensureVisible(trainButton);
        await tester.tap(trainButton);
        await tester.pumpAndSettle();
        expect(find.text('1'), findsWidgets);
        expect(tester.takeException(), isNull);

        final resetButton = find.text('Reset');
        await tester.ensureVisible(resetButton);
        await tester.tap(resetButton);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
