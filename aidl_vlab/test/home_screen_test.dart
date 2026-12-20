import 'package:aidl_vlab/main.dart';
import 'package:aidl_vlab/screens/home_screen.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('HomeScreen structure and elements verification', (tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: HomeScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final verticalScrollable = find.byType(Scrollable).first;

    // 1. Header: Greeting, User Name, Subtitle, Avatar
    expect(find.textContaining('Hi Priya'), findsOneWidget);
    expect(find.text('Self-paced AI & DL learning lab'), findsOneWidget);

    // 2. Continue Card (DL-5 Simulation from seed demo)
    expect(find.text('CONTINUE'), findsOneWidget);
    expect(find.textContaining('CNN Image Classification · Simulation'), findsOneWidget);
    expect(find.textContaining('Step 5 of 7'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);

    // 3. Quick Stats (47 Experiments, 100+ Questions, Free)
    expect(find.text('47'), findsOneWidget);
    expect(find.text('Experiments'), findsOneWidget);
    expect(find.text('100+'), findsOneWidget);
    expect(find.text('Questions'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Self-paced'), findsOneWidget);

    // 4. Start here (self-paced recommendations, no fake teacher assignments)
    expect(find.text('Start here'), findsOneWidget);
    expect(find.text('Assigned by your teacher'), findsNothing);
    expect(find.text('Due Fri'), findsNothing);
    expect(find.text('Linear Algebra Visualizer'), findsOneWidget);
    expect(find.text('Probability Distributions Simulator'), findsOneWidget);

    // 5. Learning stages section
    await tester.scrollUntilVisible(find.text('Learning stages'), 200, scrollable: verticalScrollable);
    expect(find.text('Learning stages'), findsOneWidget);

    // 6. Daily AI byte section
    await tester.scrollUntilVisible(find.text('Daily AI byte'), 200, scrollable: verticalScrollable);
    expect(find.text('Daily AI byte'), findsOneWidget);

    // 7. How every lab works (7-step model)
    await tester.scrollUntilVisible(find.text('How every lab works'), 200, scrollable: verticalScrollable);
    expect(find.text('How every lab works'), findsOneWidget);

    // 8. Popular experiments
    await tester.scrollUntilVisible(find.text('Popular experiments'), 200, scrollable: verticalScrollable);
    expect(find.text('Popular experiments'), findsOneWidget);

    // 9. Footer
    await tester.scrollUntilVisible(find.text('Report a problem'), 200, scrollable: verticalScrollable);
    expect(find.textContaining('Sardar Patel Institute of Technology'), findsOneWidget);
    expect(find.text('Report a problem'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('AppShell renders 4 navigation destinations correctly', (tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(AidlApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final navBar = find.byType(NavigationBar);
    expect(navBar, findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Home')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Labs')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Progress')), findsOneWidget);
    expect(find.descendant(of: navBar, matching: find.text('Profile')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen renders and scrolls cleanly at narrow 320x568 with zero RenderFlex overflows', (tester) async {
    final captured = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = captured.add;
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      FlutterError.onError = prev;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = AppState();
    await state.load();

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: MaterialApp(
          theme: buildTheme(),
          home: const Scaffold(body: HomeScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final verticalScrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Learning stages'), 180, scrollable: verticalScrollable);
    await tester.pump(const Duration(milliseconds: 100));

    // Scroll horizontal Learning stages list across all 6 stages (including 11-lab ML & AI).
    final horizontalScrolls = find.byWidgetPredicate(
      (w) => w is ListView && w.scrollDirection == Axis.horizontal,
    );
    expect(horizontalScrolls, findsWidgets);
    await tester.drag(horizontalScrolls.first, const Offset(-600, 0));
    await tester.pump(const Duration(milliseconds: 150));

    await tester.scrollUntilVisible(find.text('Report a problem'), 200, scrollable: verticalScrollable);
    await tester.pump(const Duration(milliseconds: 150));

    expect(
      captured.where((d) => d.exceptionAsString().contains('overflowed')),
      isEmpty,
      reason: captured.map((e) => e.exceptionAsString()).join('\n'),
    );
    expect(captured, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
