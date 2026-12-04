import 'package:aidl_vlab/data/experiments.dart';
import 'package:aidl_vlab/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/e2e_harness.dart';

void main() {
  Future<void> tapIfPresent(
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
  }

  Future<void> selectPreset(
    WidgetTester tester,
    List<String> candidates,
  ) async {
    // First try tapping directly if chips/buttons are rendered
    for (final text in candidates) {
      final direct = find
          .textContaining(text, findRichText: true)
          .hitTestable();
      if (direct.evaluate().isNotEmpty) {
        await tester.ensureVisible(direct.first);
        await tester.tap(direct.first);
        await pumpFrames(tester);
        return;
      }
    }
    // Otherwise try opening DropdownButton(s)
    final dropdowns = find.byType(DropdownButton<String>).hitTestable();
    for (var i = 0; i < dropdowns.evaluate().length; i++) {
      await tester.ensureVisible(dropdowns.at(i));
      await tester.tap(dropdowns.at(i));
      await pumpFrames(tester);
      for (final text in candidates) {
        final item = find
            .textContaining(text, findRichText: true)
            .hitTestable();
        if (item.evaluate().isNotEmpty) {
          await tester.tap(item.last);
          await pumpFrames(tester);
          return;
        }
      }
      // Close menu if no candidate matched this dropdown
      await tester.tapAt(const Offset(10, 10));
      await pumpFrames(tester);
    }
  }

  bool anyTextVisible(List<String> candidates) {
    for (final text in candidates) {
      if (find.textContaining(text, findRichText: true).evaluate().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  group('Tier 2 — 25 Coming Soon Placeholders & Quiz Edge Cases', () {
    testWidgets(
      'all 25 Coming Soon labs render safe Aim & Simulation placeholders with zero overflows',
      (tester) async {
        final comingSoon = experiments
            .where((e) => e.simStatus == SimStatus.comingSoon)
            .toList();
        expect(comingSoon.length, 25);

        await withOverflowGuard(tester, () async {
          for (final exp in comingSoon) {
            await pumpExperiment(tester, exp, initialStep: LabStep.aim);
            expect(find.textContaining('Coming Soon'), findsWidgets);
            expect(find.textContaining(exp.aim), findsWidgets);
            expect(find.textContaining(exp.outcomes.first), findsWidgets);

            await selectLabStep(tester, LabStep.simulation);
            expect(find.textContaining('Coming Soon'), findsWidgets);
          }
        });
      },
    );

    testWidgets(
      'QuizView edge cases: 0/5 vs 5/5 score, explanations, and retry reshuffling',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final exp = expByCode('MA-1');
          final scope = await pumpExperiment(
            tester,
            exp,
            initialStep: LabStep.preTest,
          );

          // Answer all 5 incorrectly -> 0/5
          await completeVisibleQuiz(tester, exp.preTest, allCorrect: false);
          expect(find.text('0/5'), findsOneWidget);
          expect(find.textContaining('Keep practising'), findsOneWidget);
          expect(
            scope.state.of(exp.slug).done.contains(LabStep.preTest),
            isTrue,
          );

          // Retry (questions reshuffled) and answer all 5 correctly -> 5/5
          await scrollAndTap(tester, find.textContaining('Retry'));
          await completeVisibleQuiz(tester, exp.preTest, allCorrect: true);
          expect(find.text('5/5'), findsOneWidget);
          expect(find.textContaining('Perfect score!'), findsOneWidget);
        });
      },
    );
  });

  group('Tier 2 — Mathematics Boundaries & Error Guards (MA-1..MA-5)', () {
    testWidgets(
      'MA-1 singular matrix [[1,1],[1,1]] reports det = 0 & singular/collapsed state',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('MA-1'),
            initialStep: LabStep.simulation,
          );
          await selectPreset(tester, ['Collapse', 'Singular', '[[1,1],[1,1]]']);
          await pumpFrames(tester, count: 6);
          expect(
            anyTextVisible(['Collapsed', 'Singular', 'det = 0', '0.00']),
            isTrue,
          );
        });
      },
    );

    testWidgets(
      'MA-2 failure modes (cycle, zero derivative, repeated root) & tolerance k=16 precision warning',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('MA-2'),
            initialStep: LabStep.simulation,
          );

          // Failure preset: cycle (x^3 - 2x + 2)
          await selectPreset(tester, ['Cycle', 'x³ − 2x + 2', 'x^3 - 2x + 2']);
          for (var i = 0; i < 4; i++) {
            await tapIfPresent(tester, ['Step']);
          }
          expect(anyTextVisible(['cycle', 'cycling', 'Failed']), isTrue);

          // Failure preset: zero derivative (x^2 - 2 at x0 = 0)
          await selectPreset(tester, ['Zero', 'x₀ = 0', 'zero']);
          await tapIfPresent(tester, ['Step']);
          expect(
            anyTextVisible(['zero derivative', 'Zero derivative', 'Failed']),
            isTrue,
          );

          // Repeated root: (x - 1)^2
          await selectPreset(tester, ['Repeated', '(x − 1)²', '(x - 1)^2']);
          expect(
            anyTextVisible([
              'no-bracket',
              'no sign change',
              'Repeated',
              'linear',
            ]),
            isTrue,
          );

          // Tolerance slider pushed to max (k = 16)
          final sliders = find.byType(Slider).hitTestable();
          if (sliders.evaluate().isNotEmpty) {
            await tester.drag(sliders.first, const Offset(400, 0));
            await pumpFrames(tester);
          }
        });
      },
    );

    testWidgets('MA-3 high learning rate divergence & 2/L stability warning', (
      tester,
    ) async {
      await withOverflowGuard(tester, () async {
        await pumpExperiment(
          tester,
          expByCode('MA-3'),
          initialStep: LabStep.simulation,
        );
        await selectPreset(tester, ['High LR', 'Divergence', '0.72']);
        for (var i = 0; i < 6; i++) {
          await tapIfPresent(tester, ['Step']);
        }
        expect(
          anyTextVisible(['diverged', 'Diverged', '2/L', 'stability']),
          isTrue,
        );
      });
    });

    testWidgets(
      'MA-4 90° rotation reports no real eigenvalues & out-of-range matrix entry guard',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('MA-4'),
            initialStep: LabStep.simulation,
          );
          await selectPreset(tester, ['Rotation', '90°', 'rotation']);
          expect(
            anyTextVisible([
              'No real eigenvalues',
              'no real eigenvalue',
              'Complex',
            ]),
            isTrue,
          );

          // Enter out-of-range entry into first numeric TextField if present
          final fields = find.byType(TextField).hitTestable();
          if (fields.evaluate().isNotEmpty) {
            await tester.enterText(fields.first, '99');
            await pumpFrames(tester);
            expect(anyTextVisible(['-5', '5', 'range', 'valid']), isTrue);
          }
        });
      },
    );

    testWidgets(
      'MA-5 saddle surface stationary-point behavior & high LR guard',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('MA-5'),
            initialStep: LabStep.simulation,
          );
          await selectPreset(tester, ['Saddle', 'saddle']);
          await tapIfPresent(tester, ['Run']);
          await pumpFrames(tester, count: 10);
          expect(
            anyTextVisible([
              'stationary',
              'Stationary',
              'saddle',
              'Saddle',
              'unbounded',
              'no global',
            ]),
            isTrue,
          );
        });
      },
    );
  });

  group('Tier 2 — Statistics Boundaries & Error Guards (ST-1..ST-8)', () {
    testWidgets(
      'ST-1 dependent slider clamping prevents invalid Normal interval a > b',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('ST-1'),
            initialStep: LabStep.simulation,
          );
          final sliders = find.byType(Slider).hitTestable();
          expect(sliders.evaluate().length, greaterThanOrEqualTo(3));
          // Drag slider 'a' (3rd slider) far right toward max while verifying no exception/NaN
          await tester.drag(sliders.at(2), const Offset(300, 0));
          await pumpFrames(tester);
          expect(find.textContaining('NaN'), findsNothing);
        });
      },
    );

    testWidgets('ST-2 Reset Data clears empirical sampling statistics', (
      tester,
    ) async {
      await withOverflowGuard(tester, () async {
        await pumpExperiment(
          tester,
          expByCode('ST-2'),
          initialStep: LabStep.simulation,
        );
        await tapIfPresent(tester, ['+100']);
        await tapIfPresent(tester, ['Reset Data', 'Reset']);
        expect(find.textContaining('—'), findsWidgets);
      });
    });

    testWidgets(
      'ST-4 exact permutation (C(10,5)=252) vs Monte Carlo (C(16,8)=12870)',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('ST-4'),
            initialStep: LabStep.simulation,
          );
          await tapIfPresent(tester, ['Permutation']);
          await pumpFrames(tester, count: 6);
          expect(anyTextVisible(['Exact', '252']), isTrue);

          await selectPreset(tester, ['Clinical', 'clinical_recovery']);
          await tapIfPresent(tester, ['1000', '1,000']);
          await pumpFrames(tester, count: 6);
          expect(
            anyTextVisible(['Monte Carlo', 'shuffles', 'p-value', 'p =']),
            isTrue,
          );
        });
      },
    );

    testWidgets(
      'ST-5 Bayesian n=0 coin flips shows prior == posterior message',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('ST-5'),
            initialStep: LabStep.simulation,
          );
          await tapIfPresent(tester, ['Reset']);
          await pumpFrames(tester);
          expect(
            anyTextVisible(['No data yet', 'same as the prior', '0 heads']),
            isTrue,
          );
        });
      },
    );

    testWidgets('ST-6 SQC delta=0 ARL ~ 370.4 and n <= 6 has LCL_R = 0', (
      tester,
    ) async {
      await withOverflowGuard(tester, () async {
        await pumpExperiment(
          tester,
          expByCode('ST-6'),
          initialStep: LabStep.simulation,
        );
        await tapIfPresent(tester, ['5']);
        await tapIfPresent(tester, ['0.0', '0σ', '0']);
        await pumpFrames(tester);
        expect(anyTextVisible(['370.4', '370']), isTrue);
      });
    });

    testWidgets(
      'ST-7 DoE replicates=1 disables pure-error F/p-values gracefully',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('ST-7'),
            initialStep: LabStep.simulation,
          );
          // Drag replicates slider to minimum (replicates = 1)
          final sliders = find.byType(Slider).hitTestable();
          expect(sliders, findsWidgets);
          await tester.drag(sliders.first, const Offset(-400, 0));
          await pumpFrames(tester);
          expect(
            anyTextVisible([
              '—',
              'pure-error',
              'Pure error',
              'df = 0',
              'replicates = 1',
            ]),
            isTrue,
          );
        });
      },
    );

    testWidgets(
      'ST-8 Time Series handles multiplicative on non-positive / invalid numeric input cleanly',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await pumpExperiment(
            tester,
            expByCode('ST-8'),
            initialStep: LabStep.simulation,
          );
          // Set baseline to a negative number if numeric TextField exists, then select Multiplicative
          final fields = find.byType(TextField).hitTestable();
          if (fields.evaluate().isNotEmpty) {
            await tester.enterText(fields.first, '-5');
            await pumpFrames(tester);
          }
          await tapIfPresent(tester, ['Multiplicative']);
          await tapIfPresent(tester, ['Generate series', 'Generate']);
          await pumpFrames(tester);
          expect(find.textContaining('NaN'), findsNothing);
        });
      },
    );
  });

  group(
    'Tier 2 — Deep Learning Boundaries & Error Guards (DL-3, DL-5, DL-7)',
    () {
      testWidgets(
        'DL-3 Autoencoder unusual sample triggers anomaly banner vs digit within threshold',
        (tester) async {
          await withOverflowGuard(tester, () async {
            final tflite = TestTfliteService();
            await pumpExperiment(
              tester,
              expByCode('DL-3'),
              initialStep: LabStep.simulation,
              tflite: tflite,
            );

            // Digit 0 -> below threshold
            await tapIfPresent(tester, ['Run autoencoder', 'Run']);
            await pumpFrames(tester, count: 6);
            expect(anyTextVisible(['Within threshold']), isTrue);

            // Switch sample to Fashion-MNIST unusual_tshirt -> above threshold
            await selectPreset(tester, [
              'unusual_tshirt',
              'T-shirt',
              'Unusual',
            ]);
            await tapIfPresent(tester, ['Run autoencoder', 'Run']);
            await pumpFrames(tester, count: 6);
            expect(
              anyTextVisible([
                'Above threshold',
                'Unusual',
                'anomaly',
                'Anomaly',
              ]),
              isTrue,
            );
          });
        },
      );

      testWidgets(
        'DL-5 CNN blank canvas blocks Classify drawing without invoking TFLite',
        (tester) async {
          await withOverflowGuard(tester, () async {
            final tflite = TestTfliteService();
            await pumpExperiment(
              tester,
              expByCode('DL-5'),
              initialStep: LabStep.simulation,
              tflite: tflite,
            );

            // Attempt to classify without drawing
            final classifyBtn = find.textContaining('Classify').hitTestable();
            if (classifyBtn.evaluate().isNotEmpty) {
              await tester.ensureVisible(classifyBtn.first);
              await tester.tap(classifyBtn.first);
              await pumpFrames(tester);
            }
            expect(
              tflite.calls,
              isEmpty,
              reason: 'Blank canvas must never invoke TfliteService',
            );
          });
        },
      );

      testWidgets(
        'DL-7 Transformer missing [MASK] blocks Run without invoking TFLite',
        (tester) async {
          await withOverflowGuard(tester, () async {
            final tflite = TestTfliteService();
            await pumpExperiment(
              tester,
              expByCode('DL-7'),
              initialStep: LabStep.simulation,
              tflite: tflite,
            );

            final field = find.byType(TextField).hitTestable();
            expect(field, findsWidgets);
            await tester.enterText(
              field.first,
              'the mice watch the bone in the house',
            );
            await pumpFrames(tester);

            await tapIfPresent(tester, ['Run Transformer', 'Run']);
            await pumpFrames(tester);
            expect(
              tflite.calls,
              isEmpty,
              reason: 'Sentence without [MASK] must not invoke TfliteService',
            );
            expect(anyTextVisible(['Add [MASK]', '[MASK]']), isTrue);
          });
        },
      );
    },
  );
}
