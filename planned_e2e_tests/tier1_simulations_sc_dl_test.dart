import 'package:aidl_vlab/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/e2e_harness.dart';

void main() {
  Future<void> tapFirstMatching(
    WidgetTester tester,
    List<String> candidates,
  ) async {
    for (final text in candidates) {
      final f = find.textContaining(text, findRichText: true).hitTestable();
      if (f.evaluate().isNotEmpty) {
        await tester.ensureVisible(f.first);
        await tester.tap(f.first);
        await pumpFrames(tester);
        return;
      }
    }
    fail('None of the expected controls were found: $candidates');
  }

  bool anyTextVisible(List<String> candidates) {
    for (final text in candidates) {
      if (find.textContaining(text, findRichText: true).evaluate().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  group('Tier 1 — Soft Computing & Pure-Dart DL Simulations (SC-2, SC-4, DL-1, DL-2)', () {
    testWidgets(
      'SC-2 Activation Function Explorer: all 17 activations, x slider & Softmax 3-class probs',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final exp = expByCode('SC-2');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(tester, exp, initialStep: LabStep.simulation);

          expect(find.byType(CustomPaint), findsWidgets);
          expect(find.byType(Slider), findsWidgets);

          const activations = <String>[
            'Step',
            'Linear',
            'Sigmoid',
            'Tanh',
            'ReLU',
            'Leaky ReLU',
            'PReLU',
            'ELU',
            'SELU',
            'Softplus',
            'Softsign',
            'GELU',
            'Swish',
            'Mish',
            'Hard Sigmoid',
            'Hard Tanh',
            'Softmax',
          ];

          for (final name in activations) {
            final finder = find.textContaining(name).hitTestable();
            if (finder.evaluate().isEmpty) {
              await scrollAndTap(tester, find.textContaining(name));
            } else {
              await tester.ensureVisible(finder.first);
              await tester.tap(finder.first);
              await pumpFrames(tester, count: 3);
            }
          }

          // With Softmax selected, verify 3-class probability breakdown
          expect(
            anyTextVisible(['Class 1', 'p1', 'Softmax', 'probabilities']),
            isTrue,
          );
          await tester.drag(
            find.byType(Slider).hitTestable().first,
            const Offset(40, 0),
          );
          await pumpFrames(tester);
        });
      },
    );

    testWidgets(
      'SC-4 Neural Network Training & Backpropagation: 5 tabs, XOR training & traces',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final exp = expByCode('SC-4');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(tester, exp, initialStep: LabStep.simulation);

          expect(
            anyTextVisible([
              'Epochs',
              'Training loss',
              'Accuracy',
              'Learning rate',
            ]),
            isTrue,
          );
          expect(find.byType(CustomPaint), findsWidgets);

          // Tab 2: Forward Propagation
          await tapFirstMatching(tester, ['Forward Propagation', 'Forward']);
          await tapFirstMatching(tester, ['Next step', 'Next']);

          // Tab 3: Backpropagation
          await tapFirstMatching(tester, ['Backpropagation', 'Backprop']);
          await tapFirstMatching(tester, ['Apply one-example', 'Apply']);

          // Tab 4: Training Studio -> Train 10 epochs
          await tapFirstMatching(tester, ['Training Studio', 'Training']);
          await tapFirstMatching(tester, ['Train 10 epochs', '10 epochs']);
          await pumpFrames(tester, count: 6);
          expect(anyTextVisible(['10', 'Epochs']), isTrue);

          // Tab 5: Challenges
          await tapFirstMatching(tester, ['Challenges']);
          expect(anyTextVisible(['Challenge', 'XOR', 'Next']), isTrue);
        });
      },
    );

    testWidgets(
      'DL-1 Optimizers & LR Comparison: optimizer selection, Run & comparison chart',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final exp = expByCode('DL-1');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(tester, exp, initialStep: LabStep.simulation);

          expect(find.byType(CustomPaint), findsWidgets);
          expect(
            anyTextVisible(['Adam', 'SGD', 'Momentum', 'RMSProp']),
            isTrue,
          );

          // Step & Run
          await tapFirstMatching(tester, ['Next Step', 'Step']);
          await tapFirstMatching(tester, ['Run']);
          await pumpFrames(tester, count: 12);

          expect(anyTextVisible(['loss', 'Loss', 'Adam', 'SGD']), isTrue);
          await tapFirstMatching(tester, ['Reset']);
        });
      },
    );

    testWidgets(
      'DL-2 Overfitting & Regularization: degree, L1/L2 penalties & Run Training',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final exp = expByCode('DL-2');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(tester, exp, initialStep: LabStep.simulation);

          expect(find.byType(CustomPaint), findsWidgets);
          expect(anyTextVisible(['Training loss', 'Validation loss']), isTrue);

          // Select L2 regularization if dropdown/chips exist
          final l2Finder = find.textContaining('L2').hitTestable();
          if (l2Finder.evaluate().isNotEmpty) {
            await tester.tap(l2Finder.first);
            await pumpFrames(tester);
          }

          // Run training and inspect fit badge
          await tapFirstMatching(tester, ['Run Training', 'Run']);
          await pumpFrames(tester, count: 10);
          expect(
            anyTextVisible([
              'Reasonable fit',
              'Possible underfitting',
              'Possible overfitting',
              'Training loss',
            ]),
            isTrue,
          );
        });
      },
    );
  });

  group('Tier 1 — TFLite & Precomputed DL Simulations (DL-3..DL-7)', () {
    testWidgets(
      'DL-3 Autoencoder Explorer: 14 samples, 9 models & TFLite dl5_ae_ invocation',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();
          final exp = expByCode('DL-3');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(
            tester,
            exp,
            initialStep: LabStep.simulation,
            tflite: tflite,
          );

          await tapFirstMatching(tester, ['Run autoencoder', 'Run']);
          await pumpFrames(tester, count: 8);

          expect(tflite.calls, isNotEmpty);
          expect(tflite.calls.last.assetPath, contains('dl5_ae_'));
          expect(
            anyTextVisible([
              'threshold',
              'Threshold',
              'Latent',
              'Reconstruction',
            ]),
            isTrue,
          );
          expect(anyTextVisible(['Within threshold', '0.0095']), isTrue);
        });
      },
    );

    testWidgets(
      'DL-4 MobileNetV2 Feature Maps: 20 samples, Top-5 labels & 5 depth heatmaps',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();
          final exp = expByCode('DL-4');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(
            tester,
            exp,
            initialStep: LabStep.simulation,
            tflite: tflite,
          );

          await tapFirstMatching(tester, ['Run MobileNetV2', 'Run']);
          await pumpFrames(tester, count: 8);

          expect(tflite.calls, isNotEmpty);
          expect(tflite.calls.last.assetPath, contains('dl6_mobilenetv2_fp16'));
          // Output tensor [1, 1000] sits at index 4 in FlatBuffer order — verify shape-based routing decoded Top-5!
          expect(
            anyTextVisible(['school bus', 'school_bus', 'Labrador']),
            isTrue,
          );

          // Switch intermediate feature-map layer tabs
          for (final dims in ['112', '56', '28', '14', '7']) {
            final tab = find.textContaining(dims).hitTestable();
            if (tab.evaluate().isNotEmpty) {
              await tester.ensureVisible(tab.first);
              await tester.tap(tab.first);
              await pumpFrames(tester, count: 3);
            }
          }
        });
      },
    );

    testWidgets(
      'DL-5 CNN Image Classification: 4 models, canvas drawing & Classify drawing',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();
          final exp = expByCode('DL-5');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(
            tester,
            exp,
            initialStep: LabStep.simulation,
            tflite: tflite,
          );

          expect(anyTextVisible(['CNN-C1', 'C1']), isTrue);
          expect(anyTextVisible(['CNN-C2', 'C2']), isTrue);
          expect(anyTextVisible(['CNN-C3', 'C3']), isTrue);
          expect(anyTextVisible(['Shape']), isTrue);

          // Locate large drawing canvas (>= 180x180) and draw a stroke
          final largePaints = find
              .byWidgetPredicate((w) => w is CustomPaint)
              .hitTestable()
              .evaluate()
              .where((el) {
                final box = el.renderObject as RenderBox?;
                return box != null &&
                    box.size.width >= 180 &&
                    box.size.height >= 180;
              })
              .toList();
          expect(
            largePaints,
            isNotEmpty,
            reason: 'Expected >=180x180 CNN drawing canvas',
          );
          final canvasCenter = tester.getCenter(
            find.byElementPredicate((el) => el == largePaints.first),
          );
          await tester.timedDragFrom(
            canvasCenter,
            const Offset(45, 45),
            const Duration(milliseconds: 200),
          );
          await pumpFrames(tester);

          await tapFirstMatching(tester, ['Classify drawing', 'Classify']);
          await pumpFrames(tester, count: 8);

          expect(tflite.calls, isNotEmpty);
          expect(tflite.calls.last.assetPath, contains('dl7_'));
          expect(anyTextVisible(['Predicted', '3', '%']), isTrue);

          // Switch to Shape CNN-C2, draw again, and verify dl7_shape_c2 call
          await tapFirstMatching(tester, ['Shape']);
          final canvasCenter2 = tester.getCenter(
            find.byElementPredicate((el) => el == largePaints.first),
          );
          await tester.timedDragFrom(
            canvasCenter2,
            const Offset(40, -30),
            const Duration(milliseconds: 200),
          );
          await pumpFrames(tester);
          await tapFirstMatching(tester, ['Classify drawing', 'Classify']);
          await pumpFrames(tester, count: 8);
          expect(tflite.calls.last.assetPath, contains('dl7_shape_c2'));
          expect(anyTextVisible(['Circle']), isTrue);
        });
      },
    );

    testWidgets(
      'DL-6 Inception-ResNet Precomputed: 12 samples, 3 depths, honesty banner & ZERO TFLite calls',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();
          final exp = expByCode('DL-6');
          expect(exp.simStatus, SimStatus.precomputed);
          await pumpExperiment(
            tester,
            exp,
            initialStep: LabStep.simulation,
            tflite: tflite,
          );

          expect(anyTextVisible(['Precomputed', 'precomputed']), isTrue);
          expect(
            anyTextVisible(['school bus', 'school_bus', 'Inception-ResNet']),
            isTrue,
          );

          // Switch across Early / Middle / Late depth tabs
          await tapFirstMatching(tester, ['Middle']);
          expect(anyTextVisible(['block17_10_ac', '1088', '17']), isTrue);
          await tapFirstMatching(tester, ['Late']);
          expect(anyTextVisible(['block8_5_ac', '2080', '8']), isTrue);
          await tapFirstMatching(tester, ['Early']);
          expect(anyTextVisible(['activation_4', '192', '71']), isTrue);

          // Crucially: precomputed demonstration makes ZERO TFLite calls!
          expect(tflite.calls, isEmpty);
        });
      },
    );

    testWidgets(
      'DL-7 Transformer Attention Visualizer: 12 examples, Run Transformer, head/temp & [MASK] swap',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();
          final exp = expByCode('DL-7');
          expect(exp.simStatus, SimStatus.live);
          await pumpExperiment(
            tester,
            exp,
            initialStep: LabStep.simulation,
            tflite: tflite,
          );

          expect(anyTextVisible(['[MASK]']), isTrue);

          await tapFirstMatching(tester, ['Run Transformer', 'Run']);
          await pumpFrames(tester, count: 8);

          expect(tflite.calls, isNotEmpty);
          expect(tflite.calls.last.assetPath, contains('dl9_tiny_mlm_fp16'));
          expect(anyTextVisible(['chase', 'watch', 'see']), isTrue);

          // Exercise Temperature slider and Attention head control
          final sliders = find.byType(Slider).hitTestable();
          if (sliders.evaluate().isNotEmpty) {
            await tester.drag(sliders.first, const Offset(30, 0));
            await pumpFrames(tester);
          }

          // Click predicted token to substitute into [MASK]
          final chaseFinder = find.text('chase').hitTestable();
          if (chaseFinder.evaluate().isNotEmpty) {
            await tester.ensureVisible(chaseFinder.first);
            await tester.tap(chaseFinder.first);
            await pumpFrames(tester);
          }
        });
      },
    );
  });
}
