import 'package:aidl_vlab/data/experiments.dart';
import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/data/stages.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/e2e_harness.dart';

void main() {
  group('Tier 3 — Cross-Feature Navigation, Search & Legacy Absence', () {
    testWidgets(
      'AppShell navigates all 4 tabs, filters/searches 47 labs & excludes all legacy slugs',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final state = await setupCleanAppState();
          final tflite = TestTfliteService();
          await pumpApp(tester, state: state, tflite: tflite);

          // Home -> Labs -> Progress -> Profile -> Home
          await switchTab(tester, 'Labs');
          final searchField = find.byType(TextField).hitTestable();
          expect(searchField, findsWidgets);

          // Searching legacy terms must return zero legacy labs
          for (final legacyTerm in ['YOLOv8', 'PoseNet', 'K-Means', 'OCR']) {
            await tester.enterText(searchField.first, legacyTerm);
            await pumpFrames(tester, count: 4);
            expect(
              find.textContaining('No labs match'),
              findsWidgets,
              reason: 'Legacy term "$legacyTerm" should match 0 labs',
            );
          }

          // Clear search and verify stage names or labs are reachable
          await tester.enterText(searchField.first, '');
          await pumpFrames(tester);

          // Open MA-1 via Labs search -> ExperimentScreen -> verify Aim & back
          final ma1 = expByCode('MA-1');
          await openExperimentFromLabs(tester, ma1);
          expect(find.textContaining(ma1.title), findsWidgets);

          await tester.pageBack();
          await pumpFrames(tester, count: 6);

          await switchTab(tester, 'Progress');
          await switchTab(tester, 'Profile');
          await switchTab(tester, 'Home');
        });
      },
    );
  });

  group('Tier 3 — State Persistence, Prerequisites/Unlocks & Reset Dialog', () {
    test('AppState persists completion, quiz scores & bookmarks across reload for 47-lab slugs', () async {
      final s1 = await setupCleanAppState();
      expect(s1.completedCount, 0);

      final ma2 = expByCode('MA-2');
      final ma3 = expByCode('MA-3');
      expect(ma2.unlocks, contains('MA-3'));
      expect(ma3.prerequisites, contains('MA-2'));

      for (final step in LabStep.values) {
        s1.completeStep(ma2.slug, step);
      }
      s1.recordPostTest(ma2.slug, 9);
      s1.toggleBookmark(ma3.slug);

      // Reload a fresh AppState instance from persisted SharedPreferences
      final s2 = AppState();
      await s2.load();
      expect(s2.completedCount, 1);
      expect(s2.of(ma2.slug).completed, isTrue);
      expect(s2.of(ma2.slug).bestPost, 9);
      expect(s2.of(ma3.slug).bookmarked, isTrue);
      expect(s2.badges.any((b) => b.name == 'First Steps' && b.earned), isTrue);

      s2.resetAll();
      expect(s2.completedCount, 0);
      expect(s2.of(ma3.slug).bookmarked, isFalse);
    });

    testWidgets(
      'Bookmarking in ExperimentScreen updates ProfileScreen and Reset progress dialog clears state',
      (tester) async {
        await withOverflowGuard(tester, () async {
          final state = await setupCleanAppState();
          final tflite = TestTfliteService();
          await pumpApp(tester, state: state, tflite: tflite);

          final dl3 = expByCode('DL-3');
          await openExperimentFromLabs(tester, dl3);

          final bmBtn = find.byTooltip('Bookmark').hitTestable();
          expect(bmBtn, findsOneWidget);
          await tester.tap(bmBtn);
          await pumpFrames(tester);
          expect(state.of(dl3.slug).bookmarked, isTrue);

          await tester.pageBack();
          await pumpFrames(tester, count: 6);

          await switchTab(tester, 'Profile');
          expect(find.textContaining(dl3.title), findsWidgets);

          // Reset progress dialog -> Cancel keeps bookmark, Reset clears it
          await scrollAndTap(tester, find.text('Reset progress'));
          await tester.tap(find.text('Cancel'));
          await pumpFrames(tester);
          expect(state.of(dl3.slug).bookmarked, isTrue);

          await scrollAndTap(tester, find.text('Reset progress'));
          await tester.tap(find.text('Reset'));
          await pumpFrames(tester);
          expect(state.of(dl3.slug).bookmarked, isFalse);
        });
      },
    );
  });

  group('Tier 3 — Mobile Viewport Overflow Sweep (360x780 & 412x915)', () {
    for (final viewport in const [Size(360, 780), Size(412, 915)]) {
      testWidgets(
        'zero RenderFlex overflows across 4 tabs & all 7 lab steps at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (tester) async {
          await withOverflowGuard(tester, () async {
            final state = await setupCleanAppState();
            final tflite = TestTfliteService();
            await pumpApp(
              tester,
              state: state,
              tflite: tflite,
              viewport: viewport,
            );

            for (final tab in ['Home', 'Labs', 'Progress', 'Profile']) {
              await switchTab(tester, tab);
              await pumpFrames(tester, count: 4);
            }

            // Sweep all 7 LabSteps on a representative lab (MA-1) including real glossary modal
            final ma1 = expByCode('MA-1');
            await pumpExperiment(
              tester,
              ma1,
              initialStep: LabStep.aim,
              viewport: viewport,
              tflite: tflite,
            );

            for (final step in LabStep.values) {
              await selectLabStep(tester, step);
              if (step == LabStep.theory) {
                expect(find.textContaining('Dummy text'), findsNothing);
                final firstTerm = ma1.glossary.first;
                await scrollAndTap(tester, find.text(firstTerm.term));
                expect(find.textContaining(firstTerm.definition), findsWidgets);
                // Dismiss bottom sheet
                await tester.tapAt(const Offset(10, 10));
                await pumpFrames(tester);
              }
            }
          });
        },
      );

      testWidgets(
        'zero RenderFlex overflows on representative stage sims at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (tester) async {
          await withOverflowGuard(tester, () async {
            final tflite = TestTfliteService();
            for (final code in const ['MA-1', 'ST-1', 'SC-2', 'DL-4', 'DL-6']) {
              await pumpExperiment(
                tester,
                expByCode(code),
                initialStep: LabStep.simulation,
                viewport: viewport,
                tflite: tflite,
              );
            }
            expect(stages.length, 6);
            expect(experiments.length, 47);
          });
        },
      );
    }
  });
}
