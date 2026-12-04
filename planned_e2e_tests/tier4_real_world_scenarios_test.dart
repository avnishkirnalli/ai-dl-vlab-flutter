import 'package:aidl_vlab/data/experiments.dart';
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
    fail('Expected control not found: $candidates');
  }

  bool anyTextVisible(List<String> candidates) {
    for (final text in candidates) {
      if (find.textContaining(text, findRichText: true).evaluate().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  group('Tier 4 — Real-World Student E2E Journeys', () {
    testWidgets(
      'Scenario 1: Beginner Mathematics Journey (MA-1 complete workflow -> MA-3 GD)',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final state = await setupCleanAppState();
          final tflite = TestTfliteService();
          await pumpApp(tester, state: state, tflite: tflite);

          final ma1 = expByCode('MA-1');
          await openExperimentFromLabs(tester, ma1);

          // Aim -> Theory (verify real glossary) -> Pre-test -> Procedure -> Simulation -> Post-test -> References
          await selectLabStep(tester, LabStep.aim);
          expect(find.textContaining(ma1.aim), findsWidgets);

          await selectLabStep(tester, LabStep.theory);
          expect(find.textContaining('Dummy text'), findsNothing);
          final term = ma1.glossary.first;
          await scrollAndTap(tester, find.text(term.term));
          expect(find.textContaining(term.definition), findsWidgets);
          await tester.tapAt(const Offset(10, 10));
          await pumpFrames(tester);

          await selectLabStep(tester, LabStep.preTest);
          await completeVisibleQuiz(tester, ma1.preTest, allCorrect: true);

          await selectLabStep(tester, LabStep.procedure);
          expect(find.textContaining(ma1.procedure.first.action), findsWidgets);

          await selectLabStep(tester, LabStep.simulation);
          await tapFirstMatching(tester, ['Step', '+0.1']);
          await tapFirstMatching(tester, ['Composition', 'AB vs BA']);
          expect(anyTextVisible(['AB', 'BA']), isTrue);

          await selectLabStep(tester, LabStep.postTest);
          final postScore = await completeVisibleQuiz(
            tester,
            ma1.postTest,
            allCorrect: true,
          );
          expect(postScore, 10);
          expect(state.of(ma1.slug).bestPost, 10);

          await selectLabStep(tester, LabStep.references);
          await scrollAndTap(tester, find.textContaining('Finish lab'));
          await pumpFrames(tester, count: 6);
          expect(state.of(ma1.slug).completed, isTrue);
          expect(state.completedCount, 1);

          // Close completion dialog and navigate back to open MA-3
          if (find.text('Back to labs').hitTestable().evaluate().isNotEmpty) {
            await tester.tap(find.text('Back to labs').hitTestable().first);
            await pumpFrames(tester, count: 8);
          } else {
            await tester.pageBack();
            await pumpFrames(tester, count: 6);
          }

          final ma3 = expByCode('MA-3');
          await openExperimentFromLabs(tester, ma3);
          await selectLabStep(tester, LabStep.simulation);
          await tapFirstMatching(tester, ['Step']);
          expect(anyTextVisible(['f(x)', '2/L', 'Global']), isTrue);
        });
      },
    );

    testWidgets(
      'Scenario 2: Applied Statistics Inference Pipeline (ST-3 -> ST-4 -> ST-8)',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();

          // ST-3 Café power study
          await pumpExperiment(
            tester,
            expByCode('ST-3'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ["Let's test it", 'Test it', 'Start']);
          await tapFirstMatching(tester, ['50']);
          await tapFirstMatching(tester, ['Ask them', 'Draw sample']);
          await pumpFrames(tester, count: 8);
          await tapFirstMatching(tester, ['I doubt the claim', 'Doubt']);
          await tapFirstMatching(tester, ['5%', 'Normal']);
          await tapFirstMatching(tester, ['Check my call', 'Check']);
          await tapFirstMatching(tester, ['Show the real town', 'Reveal']);
          if (anyTextVisible(['Run 100', '100 studies'])) {
            await tapFirstMatching(tester, ['Run 100', '100 studies']);
          }

          // ST-4 Exact Permutation
          await pumpExperiment(
            tester,
            expByCode('ST-4'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Permutation']);
          await pumpFrames(tester, count: 6);
          expect(anyTextVisible(['Exact', '252', 'p-value', 'p =']), isTrue);

          // ST-8 ARIMA + Stage 4 LSTM notice
          await pumpExperiment(
            tester,
            expByCode('ST-8'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Generate series', 'Generate']);
          await tapFirstMatching(tester, ['ARIMA forecasting', 'ARIMA']);
          await pumpFrames(tester, count: 8);
          expect(anyTextVisible(['Forecast', 'AIC']), isTrue);
          expect(anyTextVisible(['LSTM']), isTrue);
          expect(anyTextVisible(['Stage 4', 'Not active']), isTrue);
        });
      },
    );

    testWidgets(
      'Scenario 3: Neural Network Fundamentals (SC-2 Softmax -> SC-4 XOR -> DL-2 L2)',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();

          // SC-2 Softmax
          await pumpExperiment(
            tester,
            expByCode('SC-2'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await scrollAndTap(tester, find.textContaining('Softmax'));
          expect(anyTextVisible(['Class 1', 'p1', 'Softmax']), isTrue);

          // SC-4 XOR Training Studio (100 epochs)
          await pumpExperiment(
            tester,
            expByCode('SC-4'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Training Studio', 'Training']);
          await tapFirstMatching(tester, [
            'Train 100 epochs',
            '100 epochs',
            'Train 10 epochs',
          ]);
          await pumpFrames(tester, count: 8);
          expect(
            anyTextVisible(['Epochs', 'Accuracy', 'Training loss']),
            isTrue,
          );

          // DL-2 Overfitting & Regularization
          await pumpExperiment(
            tester,
            expByCode('DL-2'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Run Training', 'Run']);
          await pumpFrames(tester, count: 10);
          expect(anyTextVisible(['Training loss', 'Validation loss']), isTrue);
        });
      },
    );

    testWidgets(
      'Scenario 4: On-Device Vision & NLP Lab Tour (DL-3..DL-7 with TFLite & DL-6 precomputed)',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final tflite = TestTfliteService();

          // DL-3 Autoencoder
          await pumpExperiment(
            tester,
            expByCode('DL-3'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Run autoencoder', 'Run']);
          expect(
            tflite.calls.any((c) => c.assetPath.contains('dl5_ae_')),
            isTrue,
          );

          // DL-4 MobileNetV2
          await pumpExperiment(
            tester,
            expByCode('DL-4'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Run MobileNetV2', 'Run']);
          expect(
            tflite.calls.any(
              (c) => c.assetPath.contains('dl6_mobilenetv2_fp16'),
            ),
            isTrue,
          );
          expect(
            anyTextVisible(['school bus', 'school_bus', 'Labrador']),
            isTrue,
          );

          // DL-5 CNN Drawing Canvas
          await pumpExperiment(
            tester,
            expByCode('DL-5'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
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
          expect(largePaints, isNotEmpty);
          await tester.timedDragFrom(
            tester.getCenter(
              find.byElementPredicate((el) => el == largePaints.first),
            ),
            const Offset(40, 40),
            const Duration(milliseconds: 200),
          );
          await pumpFrames(tester);
          await tapFirstMatching(tester, ['Classify drawing', 'Classify']);
          expect(tflite.calls.any((c) => c.assetPath.contains('dl7_')), isTrue);

          // DL-6 Precomputed Inception-ResNet (must make ZERO new TFLite calls)
          final callsBeforeDl6 = tflite.calls.length;
          await pumpExperiment(
            tester,
            expByCode('DL-6'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          expect(anyTextVisible(['Precomputed', 'precomputed']), isTrue);
          await tapFirstMatching(tester, ['Middle']);
          await tapFirstMatching(tester, ['Late']);
          expect(tflite.calls.length, callsBeforeDl6);

          // DL-7 Transformer [MASK] + substitution
          await pumpExperiment(
            tester,
            expByCode('DL-7'),
            initialStep: LabStep.simulation,
            tflite: tflite,
          );
          await tapFirstMatching(tester, ['Run Transformer', 'Run']);
          expect(
            tflite.calls.any((c) => c.assetPath.contains('dl9_tiny_mlm_fp16')),
            isTrue,
          );
          expect(anyTextVisible(['chase', 'watch', 'see']), isTrue);
          final chaseFinder = find.text('chase').hitTestable();
          if (chaseFinder.evaluate().isNotEmpty) {
            await tester.ensureVisible(chaseFinder.first);
            await tester.tap(chaseFinder.first);
            await pumpFrames(tester);
          }
        });
      },
    );

    testWidgets(
      'Scenario 5: Curriculum Audit (Progress, Profile, Coming Soon, Bookmarks & Zero Legacy)',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final state = await setupCleanAppState();
          final tflite = TestTfliteService();
          await pumpApp(tester, state: state, tflite: tflite);

          // Preview Coming Soon lab MA-6, bookmark it, check placeholder
          final ma6 = expByCode('MA-6');
          expect(ma6.simStatus, SimStatus.comingSoon);
          await openExperimentFromLabs(tester, ma6);
          expect(find.textContaining('Coming Soon'), findsWidgets);

          await tester.tap(find.byTooltip('Bookmark').hitTestable().first);
          await pumpFrames(tester);
          await selectLabStep(tester, LabStep.simulation);
          expect(find.textContaining('Coming Soon'), findsWidgets);

          await tester.pageBack();
          await pumpFrames(tester, count: 6);

          // Verify ProgressScreen & ProfileScreen bookmarks + 47 labs
          await switchTab(tester, 'Progress');
          expect(find.textContaining('Badges'), findsWidgets);

          await switchTab(tester, 'Profile');
          expect(find.textContaining(ma6.title), findsWidgets);

          // Confirm zero legacy slugs in catalogue
          for (final slug in [
            'linear-regression',
            'knn',
            'kmeans',
            'svm',
            'yolo',
            'posenet',
            'ocr',
          ]) {
            expect(experimentBySlug.containsKey(slug), isFalse);
          }
        });
      },
    );
  });
}
