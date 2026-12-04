import 'dart:io';

import 'package:aidl_vlab/data/experiments.dart';
import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/main.dart';
import 'package:aidl_vlab/screens/experiment_screen.dart';
import 'package:aidl_vlab/screens/home_screen.dart';
import 'package:aidl_vlab/screens/labs_screen.dart';
import 'package:aidl_vlab/screens/path_screen.dart';
import 'package:aidl_vlab/screens/profile_screen.dart';
import 'package:aidl_vlab/screens/progress_screen.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  final root = '${Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/flutter'}/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Italic']) {
    final f = File('$root/Roboto-$w.ttf');
    if (f.existsSync()) roboto.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons');
  final f = File('$root/MaterialIcons-Regular.otf');
  if (f.existsSync()) icons.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  await icons.load();
}

Future<AppState> _state() async {
  SharedPreferences.setMockInitialValues({});
  final s = AppState();
  await s.load();
  return s;
}

void _phone(WidgetTester t, [Size size = const Size(412, 915)]) {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

Future<void> _withOverflowGuard(WidgetTester t, Future<void> Function() body) async {
  final captured = <FlutterErrorDetails>[];
  final prev = FlutterError.onError;
  FlutterError.onError = captured.add;
  try {
    await body();
  } finally {
    FlutterError.onError = prev;
  }
  expect(
    captured.where((d) => d.exceptionAsString().contains('overflowed')),
    isEmpty,
    reason: 'RenderFlex overflow detected:\n${captured.map((e) => e.exceptionAsString()).join('\n')}',
  );
  expect(captured, isEmpty, reason: captured.map((e) => e.exceptionAsString()).join('\n'));
  expect(t.takeException(), isNull);
}

void main() {
  setUpAll(_loadFonts);

  for (final (i, label) in ['Home', 'Labs', 'Progress', 'Profile'].indexed) {
    testWidgets('AppShell tab $i ($label) renders without error', (t) async {
      _phone(t);
      final s = await _state();
      await t.pumpWidget(AidlApp(state: s));
      await t.pump(const Duration(milliseconds: 100));
      if (i > 0) {
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      }
      for (var k = 0; k < 5; k++) {
        await t.pump(const Duration(milliseconds: 120));
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('PathScreen renders stage compatibility path cleanly', (t) async {
    _phone(t);
    final s = await _state();
    await t.pumpWidget(
      AppScope(
        state: s,
        child: MaterialApp(
          theme: buildTheme(),
          home: PathScreen(path: learningPaths.first),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text(learningPaths.first.name), findsWidgets);
    expect(t.takeException(), isNull);
  });

  for (final code in ['DL-5', 'ML-1']) {
    for (final step in LabStep.values) {
      testWidgets('ExperimentScreen $code step ${step.name} renders cleanly', (t) async {
        _phone(t);
        final s = await _state();
        final exp = experimentByCode[code]!;
        await t.pumpWidget(
          AppScope(
            state: s,
            child: MaterialApp(
              theme: buildTheme(),
              home: ExperimentScreen(exp: exp, initialStep: step),
            ),
          ),
        );
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }

        if (step == LabStep.preTest || step == LabStep.postTest) {
          expect(find.textContaining('questions coming soon'), findsOneWidget);
        } else if (step == LabStep.simulation) {
          if (exp.simStatus == SimStatus.comingSoon) {
            expect(find.text('Coming Soon'), findsOneWidget);
          } else {
            expect(find.textContaining(exp.simStatus.label), findsOneWidget);
          }
        }
        expect(t.takeException(), isNull);
      });
    }
  }

  group('M1.2 Responsive Mobile Viewports & UI Hardening', () {
    const mobileViewports = [Size(360, 780), Size(412, 915), Size(320, 568)];

    for (final viewport in mobileViewports) {
      testWidgets('AppShell 4 tabs scroll and filter cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}', (t) async {
        await _withOverflowGuard(t, () async {
          _phone(t, viewport);
          final s = await _state();
          // Seed a started Coming Soon lab with non-null bestPost and empty postTest to guard against '/0'.
          final ml1 = experimentByCode['ML-1']!;
          s.open(ml1.slug, LabStep.aim);
          s.recordPostTest(ml1.slug, 4);

          await t.pumpWidget(AidlApp(state: s));
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }

          // 1. Home tab: scroll vertically + scroll horizontal Learning paths across 11-lab ML
          final homeScroll = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(HomeScreen), matching: find.text('Daily AI byte')),
            200,
            scrollable: homeScroll,
          );
          final horizLists = find.descendant(
            of: find.byType(HomeScreen),
            matching: find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal),
          );
          await t.ensureVisible(horizLists.first);
          await t.drag(horizLists.first, const Offset(-550, 0));
          await t.pump(const Duration(milliseconds: 100));
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(HomeScreen), matching: find.text('Report a problem')),
            220,
            scrollable: homeScroll,
          );

          // 2. Labs tab: filter by stage & honesty status, defaults to grouped by 6 stages, toggle works
          await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Labs')));
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          await t.tap(find.descendant(of: find.byType(LabsScreen), matching: find.text('Precomputed demonstration')).first);
          await t.pump(const Duration(milliseconds: 150));
          expect(find.descendant(of: find.byType(LabsScreen), matching: find.text('Inception-ResNet Feature Visualization')), findsOneWidget);
          await t.tap(find.descendant(of: find.byType(LabsScreen), matching: find.text('All')).first);
          await t.pump(const Duration(milliseconds: 150));

          await t.tap(find.byTooltip('Show as list').hitTestable());
          for (var k = 0; k < 4; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          await t.tap(find.byTooltip('Group by stage').hitTestable());
          for (var k = 0; k < 4; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          final labsScroll = find.descendant(of: find.byType(LabsScreen), matching: find.byType(Scrollable)).first;
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(LabsScreen), matching: find.text('Stage 6: Artificial Intelligence')),
            300,
            scrollable: labsScroll,
          );

          // 3. Progress tab: scroll down to Badges GridView & Scores (verifying no '/0')
          await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Progress')));
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          final progressScroll = find.descendant(of: find.byType(ProgressScreen), matching: find.byType(Scrollable)).first;
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(ProgressScreen), matching: find.text('Badges')),
            200,
            scrollable: progressScroll,
          );
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(ProgressScreen), matching: find.text('Scores')),
            250,
            scrollable: progressScroll,
          );
          await t.pump(const Duration(milliseconds: 100));
          expect(find.descendant(of: find.byType(ProgressScreen), matching: find.textContaining('/0')), findsNothing);

          // 4. Profile tab: verify dynamic 22/47 count and zero '13 labs'
          await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          final profileScroll = find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first;
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(ProfileScreen), matching: find.text('Offline mode')),
            200,
            scrollable: profileScroll,
          );
          expect(find.text('Theory & tests for 22 active (47 total) labs'), findsOneWidget);
          expect(find.textContaining('13 labs'), findsNothing);
        });
      });
    }

    for (final viewport in const [Size(360, 780), Size(320, 568)]) {
      testWidgets('PathScreen renders 11-lab ML & AI paths cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}', (t) async {
        for (final pathIndex in [3, 5]) {
          await _withOverflowGuard(t, () async {
            _phone(t, viewport);
            final s = await _state();
            final path = learningPaths[pathIndex];
            await t.pumpWidget(
              AppScope(
                state: s,
                child: MaterialApp(theme: buildTheme(), home: PathScreen(path: path)),
              ),
            );
            for (var k = 0; k < 5; k++) {
              await t.pump(const Duration(milliseconds: 100));
            }
            expect(find.text(path.name), findsWidgets);
            await t.drag(find.byType(CustomScrollView), const Offset(0, -350));
            await t.pump(const Duration(milliseconds: 150));
          });
        }
      });
    }

    for (final viewport in const [Size(360, 780), Size(412, 915)]) {
      testWidgets('ExperimentScreen DL-5, DL-6 (Precomputed), ML-1 (Coming Soon) UI & glossary at ${viewport.width.toInt()}x${viewport.height.toInt()}', (t) async {
        await _withOverflowGuard(t, () async {
          _phone(t, viewport);

          // DL-6 Aim: Precomputed demonstration + Prerequisites + Unlocks
          final dl6 = experimentByCode['DL-6']!;
          final s1 = await _state();
          await t.pumpWidget(
            AppScope(
              state: s1,
              child: MaterialApp(
                theme: buildTheme(),
                home: ExperimentScreen(key: const ValueKey('dl6-aim'), exp: dl6, initialStep: LabStep.aim),
              ),
            ),
          );
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          expect(find.text('Precomputed demonstration'), findsOneWidget);
          expect(find.textContaining('DL-5: CNN Image Classification'), findsOneWidget);
          expect(find.textContaining('Capstone lab in Deep Learning'), findsOneWidget);

          // DL-5 Theory: Real glossary modal, zero dummy text, zero explainer video
          final dl5 = experimentByCode['DL-5']!;
          await t.pumpWidget(
            AppScope(
              state: s1,
              child: MaterialApp(
                theme: buildTheme(),
                home: ExperimentScreen(key: const ValueKey('dl5-theory'), exp: dl5, initialStep: LabStep.theory),
              ),
            ),
          );
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          expect(find.textContaining('3-min explainer video'), findsNothing);
          expect(find.textContaining('Dummy text'), findsNothing);
          final firstGlossary = dl5.glossary.first;
          final chip = find.text(firstGlossary.term);
          await t.ensureVisible(chip);
          await t.tap(chip);
          await t.pump(const Duration(milliseconds: 300));
          expect(find.text(firstGlossary.definition), findsOneWidget);
          expect(find.textContaining('Dummy text'), findsNothing);
          await t.tapAt(const Offset(10, 10));
          await t.pump(const Duration(milliseconds: 300));

          // ML-1 References -> Finish lab -> CompletionDialog empty postTest guard ('—', no '/0')
          final ml1 = experimentByCode['ML-1']!;
          s1.recordPostTest(ml1.slug, 3);
          await t.pumpWidget(
            AppScope(
              state: s1,
              child: MaterialApp(
                theme: buildTheme(),
                home: ExperimentScreen(key: const ValueKey('ml1-refs'), exp: ml1, initialStep: LabStep.references),
              ),
            ),
          );
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          await t.tap(find.text('Finish lab ✓'));
          await t.pump(const Duration(milliseconds: 300));
          expect(find.text('Almost there!'), findsOneWidget);
          expect(find.textContaining('/0'), findsNothing);
          expect(find.text('—'), findsOneWidget);
          await t.tap(find.text('Back to labs'));
          await t.pump(const Duration(milliseconds: 200));

          // ML-1 Simulation: hides Help & Full screen for Coming Soon, shows Coming Soon once
          await t.pumpWidget(
            AppScope(
              state: s1,
              child: MaterialApp(
                theme: buildTheme(),
                home: ExperimentScreen(key: const ValueKey('ml1-sim'), exp: ml1, initialStep: LabStep.simulation),
              ),
            ),
          );
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 100));
          }
          expect(find.text('Coming Soon'), findsOneWidget);
          expect(find.byTooltip('Help'), findsNothing);
          expect(find.byTooltip('Full screen'), findsNothing);
        });
      });
    }

    testWidgets('AppShell 4 tabs render without overflow at textScaleFactor 1.5x (360x780)', (t) async {
      await _withOverflowGuard(t, () async {
        _phone(t, const Size(360, 780));
        t.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

        final s = await _state();
        await t.pumpWidget(AidlApp(state: s));
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }

        // Home: Learning paths, How every lab works, Popular experiments, Footer
        final homeScroll = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(HomeScreen), matching: find.text('Daily AI byte')),
          200,
          scrollable: homeScroll,
        );
        final horizLists = find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal),
        );
        await t.ensureVisible(horizLists.first);
        await t.pump(const Duration(milliseconds: 100));
        await t.drag(horizLists.first, const Offset(-400, 0));
        await t.pump(const Duration(milliseconds: 100));

        await t.scrollUntilVisible(
          find.descendant(of: find.byType(HomeScreen), matching: find.text('Report a problem')),
          220,
          scrollable: homeScroll,
        );
        await t.ensureVisible(horizLists.last);
        await t.pump(const Duration(milliseconds: 100));
        await t.drag(horizLists.last, const Offset(-300, 0));
        await t.pump(const Duration(milliseconds: 100));

        // Labs
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Labs')));
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final labsScroll = find.descendant(of: find.byType(LabsScreen), matching: find.byType(Scrollable)).first;
        await t.drag(labsScroll, const Offset(0, -300));
        await t.pump(const Duration(milliseconds: 100));

        // Progress: This week, Badges, Scores
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Progress')));
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final progressScroll = find.descendant(of: find.byType(ProgressScreen), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProgressScreen), matching: find.text('This week')),
          150,
          scrollable: progressScroll,
        );
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProgressScreen), matching: find.text('Badges')),
          200,
          scrollable: progressScroll,
        );
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProgressScreen), matching: find.text('Scores')),
          250,
          scrollable: progressScroll,
        );

        // Profile
        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')));
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final profileScroll = find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProfileScreen), matching: find.text('Offline mode')),
          200,
          scrollable: profileScroll,
        );
      });
    });

    testWidgets('HomeScreen & ProgressScreen render without overflow at textScaleFactor 1.8x (320x568)', (t) async {
      await _withOverflowGuard(t, () async {
        _phone(t, const Size(320, 568));
        t.platformDispatcher.textScaleFactorTestValue = 1.8;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

        final s = await _state();
        await t.pumpWidget(AidlApp(state: s));
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }

        final homeScroll = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(HomeScreen), matching: find.text('Daily AI byte')),
          200,
          scrollable: homeScroll,
        );
        final horizLists = find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal),
        );
        await t.ensureVisible(horizLists.first);
        await t.pump(const Duration(milliseconds: 100));
        await t.drag(horizLists.first, const Offset(-450, 0));
        await t.pump(const Duration(milliseconds: 100));

        await t.scrollUntilVisible(
          find.descendant(of: find.byType(HomeScreen), matching: find.text('Report a problem')),
          220,
          scrollable: homeScroll,
        );
        await t.ensureVisible(horizLists.last);
        await t.pump(const Duration(milliseconds: 100));
        await t.drag(horizLists.last, const Offset(-350, 0));
        await t.pump(const Duration(milliseconds: 100));

        await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Progress')));
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final progressScroll = find.descendant(of: find.byType(ProgressScreen), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProgressScreen), matching: find.text('This week')),
          150,
          scrollable: progressScroll,
        );
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProgressScreen), matching: find.text('Badges')),
          200,
          scrollable: progressScroll,
        );
        await t.scrollUntilVisible(
          find.descendant(of: find.byType(ProgressScreen), matching: find.text('Scores')),
          250,
          scrollable: progressScroll,
        );
      });
    });

    for (final viewport in const [Size(320, 568), Size(360, 780)]) {
      testWidgets('ProgressScreen renders 100% completion without overflow at textScaleFactor 2.0x (${viewport.width.toInt()}x${viewport.height.toInt()})', (t) async {
        _phone(t, viewport);
        t.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

        final s = await _state();
        for (final exp in experiments) {
          for (final step in LabStep.values) {
            s.completeStep(exp.slug, step);
          }
          if (exp.postTest.isNotEmpty) {
            s.recordPostTest(exp.slug, exp.postTest.length);
          }
        }

        await _withOverflowGuard(t, () async {
          await t.pumpWidget(
            AppScope(
              state: s,
              child: MaterialApp(theme: buildTheme(), home: const Scaffold(body: ProgressScreen())),
            ),
          );
          for (var k = 0; k < 8; k++) {
            await t.pump(const Duration(milliseconds: 200));
          }
          expect(find.text('100%'), findsWidgets);

          final progressScroll = find.descendant(of: find.byType(ProgressScreen), matching: find.byType(Scrollable)).first;
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(ProgressScreen), matching: find.text('This week')),
            150,
            scrollable: progressScroll,
          );
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(ProgressScreen), matching: find.text('Badges')),
            200,
            scrollable: progressScroll,
          );
          await t.scrollUntilVisible(
            find.descendant(of: find.byType(ProgressScreen), matching: find.text('Scores')),
            300,
            scrollable: progressScroll,
            maxScrolls: 100,
          );
        });
      });

      testWidgets('PathScreen renders 100% completion without overflow at textScaleFactor 2.0x (${viewport.width.toInt()}x${viewport.height.toInt()})', (t) async {
        _phone(t, viewport);
        t.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

        final s = await _state();
        for (final exp in experiments) {
          for (final step in LabStep.values) {
            s.completeStep(exp.slug, step);
          }
          if (exp.postTest.isNotEmpty) {
            s.recordPostTest(exp.slug, exp.postTest.length);
          }
        }

        await _withOverflowGuard(t, () async {
          await t.pumpWidget(
            AppScope(
              state: s,
              child: MaterialApp(theme: buildTheme(), home: PathScreen(path: learningPaths.first)),
            ),
          );
          for (var k = 0; k < 5; k++) {
            await t.pump(const Duration(milliseconds: 150));
          }
          expect(find.text('100%'), findsOneWidget);
        });
      });
    }

    testWidgets('LabsScreen scales chip rails cleanly at textScaleFactor 2.0x (320x568)', (t) async {
      _phone(t, const Size(320, 568));
      t.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      final s = await _state();
      await _withOverflowGuard(t, () async {
        await t.pumpWidget(
          AppScope(
            state: s,
            child: MaterialApp(theme: buildTheme(), home: const Scaffold(body: LabsScreen())),
          ),
        );
        for (var k = 0; k < 5; k++) {
          await t.pump(const Duration(milliseconds: 100));
        }

        final horizLists = find.descendant(
          of: find.byType(LabsScreen),
          matching: find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.horizontal),
        );
        expect(horizLists, findsNWidgets(2));
        expect(t.getSize(horizLists.first).height, greaterThanOrEqualTo(64.0));
        expect(t.getSize(horizLists.last).height, greaterThanOrEqualTo(64.0));
      });
    });
  });
}
