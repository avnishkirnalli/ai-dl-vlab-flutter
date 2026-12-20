import 'package:aidl_vlab/screens/auth_screen.dart';
import 'package:aidl_vlab/screens/profile_screen.dart';
import 'package:aidl_vlab/services/auth_service.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthService extends AuthService {
  UserProfile? _profile;
  String? _error;
  String? _info;
  bool nextSignUpNeedsConfirmation = true;
  bool nextSignInSucceeds = true;
  int signOutCalls = 0;

  FakeAuthService({UserProfile? initialProfile}) : _profile = initialProfile;

  @override
  bool get isConfigured => true;

  @override
  bool get isLoading => false;

  @override
  UserProfile? get profile => _profile;

  @override
  String? get errorMessage => _error;

  @override
  String? get infoMessage => _info;

  @override
  void clearMessages() {
    _error = null;
    _info = null;
    notifyListeners();
  }

  @override
  Future<void> refreshProfile() async {
    notifyListeners();
  }

  @override
  Future<bool> signIn({required String email, required String password}) async {
    if (!nextSignInSucceeds) {
      _error = 'Invalid login credentials.';
      notifyListeners();
      return false;
    }
    _profile = UserProfile(
      id: 'u1',
      email: email,
      fullName: 'Aarav Kulkarni',
      role: 'student',
    );
    _info = 'Signed in successfully.';
    notifyListeners();
    return true;
  }

  @override
  Future<({bool success, bool needsEmailConfirmation})> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (nextSignUpNeedsConfirmation) {
      _info = 'Registration successful! Check your email to confirm your account.';
      notifyListeners();
      return (success: true, needsEmailConfirmation: true);
    }
    _profile = UserProfile(id: 'u2', email: email, fullName: fullName);
    notifyListeners();
    return (success: true, needsEmailConfirmation: false);
  }

  @override
  Future<bool> updateFullName(String fullName) async {
    if (_profile == null) return false;
    _profile = _profile!.copyWith(fullName: fullName);
    notifyListeners();
    return true;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _profile = null;
    notifyListeners();
  }
}

void main() {
  Widget wrapApp({
    required AuthService auth,
    required AppState state,
    required Widget child,
  }) {
    return AuthScope(
      service: auth,
      child: AppScope(
        state: state,
        child: MaterialApp(theme: buildTheme(), home: Scaffold(body: child)),
      ),
    );
  }

  group('UserProfile model helpers', () {
    test('derives displayName, firstName, and roleLabel cleanly', () {
      const p = UserProfile(
        id: '1',
        email: 'aarav.k@spit.ac.in',
        fullName: 'Aarav Kulkarni',
        role: 'instructor',
      );
      expect(p.displayName, 'Aarav Kulkarni');
      expect(p.firstName, 'Aarav');
      expect(p.roleLabel, 'Instructor');

      const empty = UserProfile(id: '2', email: 'maya@spit.ac.in', fullName: '');
      expect(empty.displayName, 'maya');
      expect(empty.firstName, 'maya');
      expect(empty.roleLabel, 'Student');
    });
  });

  group('ProfileScreen with Supabase Auth', () {
    testWidgets('signed-out state removes Google/mock data at 320x568', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = FakeAuthService();
      final state = AppState();
      await tester.pumpWidget(
        wrapApp(auth: auth, state: state, child: const ProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Guest Learner'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);

      // No unsupported Google sign-in or hardcoded demo user data.
      expect(find.textContaining('Google'), findsNothing);
      expect(find.textContaining('Priya Sharma'), findsNothing);
      expect(find.textContaining('priya.sharma@spit.ac.in'), findsNothing);
      expect(find.textContaining('TE Comps'), findsNothing);
    });

    testWidgets('signed-in state displays profile, updates name, and signs out', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = FakeAuthService(
        initialProfile: const UserProfile(
          id: 'u1',
          email: 'aarav@spit.ac.in',
          fullName: 'Aarav Kulkarni',
          role: 'student',
        ),
      );
      final state = AppState();
      await tester.pumpWidget(
        wrapApp(auth: auth, state: state, child: const ProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Aarav Kulkarni'), findsWidgets);
      expect(find.text('aarav@spit.ac.in'), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Signed in with Email'), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);

      // Edit display name via account section
      await tester.tap(find.text('Edit display name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Aarav Mehta');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Aarav Mehta'), findsWidgets);

      // Sign out with confirmation dialog
      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(auth.signOutCalls, 1);
      await tester.drag(find.byType(ListView), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text('Guest Learner'), findsOneWidget);
    });
  });

  group('AuthScreen Email & Password flows', () {
    testWidgets('validates and handles email confirmation on register at 320x568', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = FakeAuthService()..nextSignUpNeedsConfirmation = true;
      final state = AppState();
      await tester.pumpWidget(
        AuthScope(
          service: auth,
          child: AppScope(
            state: state,
            child: MaterialApp(
              theme: buildTheme(),
              home: const AuthScreen(initialRegister: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Google'), findsNothing);

      // Trigger validation errors
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your name.'), findsOneWidget);

      // Fill valid registration fields
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Riya Shah');
      await tester.enterText(fields.at(1), 'riya@spit.ac.in');
      await tester.enterText(fields.at(2), 'StrongPass123');
      await tester.enterText(fields.at(3), 'StrongPass123');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('check your email'), findsOneWidget);
    });

    testWidgets('shows invalid credentials error on failed sign in', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = FakeAuthService()..nextSignInSucceeds = false;
      final state = AppState();
      await tester.pumpWidget(
        AuthScope(
          service: auth,
          child: AppScope(
            state: state,
            child: MaterialApp(theme: buildTheme(), home: const AuthScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'bad@spit.ac.in');
      await tester.enterText(fields.at(1), 'WrongPass123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Invalid login credentials.'), findsOneWidget);
    });
  });
}
