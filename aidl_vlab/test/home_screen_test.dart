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

    // 1. Header: Greeting, User Name, Streak, Avatar
    expect(find.textContaining('Hi Priya'), findsOneWidget);
    expect(find.textContaining('7-day streak · keep going!'), findsOneWidget);

    // 2. Continue Card (CNN Simulation from seed demo)
    expect(find.text('CONTINUE'), findsOneWidget);
    expect(find.textContaining('CNN · Simulation'), findsOneWidget);
    expect(find.textContaining('Step 5 of 7'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);

    // 3. Quick Stats (13 Experiments, 100+ Questions, Free)
    expect(find.text('13'), findsOneWidget);
    expect(find.text('Experiments'), findsOneWidget);
    expect(find.text('100+'), findsOneWidget);
    expect(find.text('Questions'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('No login needed'), findsOneWidget);

    // 4. Assigned by your teacher section
    expect(find.text('Assigned by your teacher'), findsOneWidget);
    expect(find.text('K-Means Clustering'), findsOneWidget);
    expect(find.text('Support Vector Machine'), findsOneWidget);
    expect(find.text('Due Fri'), findsNWidgets(2));

    // 5. Learning paths section
    await tester.scrollUntilVisible(find.text('Learning paths'), 200, scrollable: verticalScrollable);
    expect(find.text('Learning paths'), findsOneWidget);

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

    // Ensure no unhandled exceptions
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
  });

  testWidgets('AppShell renders global AppBar with LanguageButton containing 8 language options', (tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(AidlApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Global AppBar is present with branding
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('AI-DL Virtual Lab'), findsOneWidget);

    // Initial language indicator in AppBar should show EN
    final appBarLangButton = find.descendant(of: find.byType(AppBar), matching: find.text('EN'));
    expect(appBarLangButton, findsOneWidget);

    // Tap language button to open the menu
    await tester.tap(appBarLangButton);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Verify all 8 languages are listed
    final expectedLanguages = [
      'English',
      'Hindi',
      'Marathi',
      'Gujarati',
      'Kannada',
      'Tamil',
      'Telugu',
      'Punjabi',
    ];

    for (final lang in expectedLanguages) {
      expect(find.byWidgetPredicate((w) => w is PopupMenuItem<String> && w.value == lang), findsOneWidget);
    }

    // Select Kannada
    await tester.tap(find.text('Kannada'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Verify selected language changed to KN in state and UI
    expect(state.selectedLanguage, 'Kannada');
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('KN')), findsOneWidget);
  });
}
