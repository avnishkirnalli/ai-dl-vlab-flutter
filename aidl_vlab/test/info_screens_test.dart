import 'package:aidl_vlab/screens/about_screen.dart';
import 'package:aidl_vlab/screens/contact_screen.dart';
import 'package:aidl_vlab/screens/team_screen.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, Widget page, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(theme: buildTheme(), home: page));
    await tester.pumpAndSettle();
  }

  group('AboutScreen', () {
    testWidgets('renders cleanly at 320x568', (tester) async {
      await pumpAt(tester, const AboutScreen(), const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Make difficult ideas observable.'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('WHAT EXISTS TODAY'),
        300,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('WHAT EXISTS TODAY'), findsOneWidget);
    });
  });

  group('TeamScreen', () {
    testWidgets('renders faculty and alumni members cleanly at 320x568', (tester) async {
      Future<TeamData> fakeLoader() async => const TeamData(
            faculty: [
              TeamFaculty(
                fullName: 'Prof. Dhananjay R. Kalbande',
                designation: 'Founder & Mentor',
              ),
            ],
            members: [
              TeamMember(
                fullName: 'Rajas Bhope',
                teamCategory: 'development',
                membershipStatus: 'past',
              ),
            ],
          );

      await pumpAt(tester, TeamScreen(loader: fakeLoader), const Size(320, 568));
      expect(tester.takeException(), isNull);
      expect(find.text('Prof. Dhananjay R. Kalbande'), findsOneWidget);
      expect(find.text('Founder & Mentor'), findsOneWidget);
      expect(find.text('CURRENT TEAM (2026-2027)'), findsOneWidget);
      expect(find.text('Arya Kadam'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Avnish Kirnalli'), findsOneWidget);
      expect(find.text('Rajas Bhope'), findsOneWidget);
    });

    testWidgets('shows retry button when Supabase fetch fails', (tester) async {
      Future<TeamData> failingLoader() async => throw Exception('offline');

      await pumpAt(tester, TeamScreen(loader: failingLoader), const Size(412, 915));
      expect(tester.takeException(), isNull);
      expect(find.text('Could not load team directory.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('ContactScreen', () {
    testWidgets('validates feedback locally at 320x568', (tester) async {
      await pumpAt(tester, const ContactScreen(), const Size(320, 568));
      expect(tester.takeException(), isNull);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Riya');
      await tester.enterText(fields.at(1), 'riya@spit.ac.in');
      await tester.enterText(fields.at(2), 'Feedback');
      await tester.enterText(fields.at(3), 'Great lab!');
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate feedback'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('validated locally'), findsOneWidget);
    });
  });
}
