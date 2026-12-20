import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// User profile row mirroring `public.profiles` in Supabase.
class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String role; // 'student', 'instructor', or 'admin'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.role = 'student',
    this.createdAt,
    this.updatedAt,
  });

  String get displayName {
    final trimmed = fullName.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final at = email.indexOf('@');
    return at > 0 ? email.substring(0, at) : 'Learner';
  }

  String get firstName {
    final parts = displayName.split(RegExp(r'\s+'));
    return parts.firstWhere((p) => p.isNotEmpty, orElse: () => 'Learner');
  }

  String get roleLabel {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Admin';
      case 'instructor':
        return 'Instructor';
      default:
        return 'Student';
    }
  }

  IconData get roleIcon {
    switch (role.toLowerCase()) {
      case 'admin':
        return Icons.admin_panel_settings_rounded;
      case 'instructor':
        return Icons.co_present_rounded;
      default:
        return Icons.school_rounded;
    }
  }

  UserProfile copyWith({
    String? fullName,
    String? role,
    DateTime? updatedAt,
  }) =>
      UserProfile(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        role: role ?? this.role,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// Abstract authentication & profile controller injected via [AuthScope].
abstract class AuthService extends ChangeNotifier {
  bool get isConfigured;
  bool get isLoading;
  bool get isSignedIn => profile != null;
  UserProfile? get profile;
  String? get errorMessage;
  String? get infoMessage;

  Future<bool> signIn({
    required String email,
    required String password,
  });

  Future<({bool success, bool needsEmailConfirmation})> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<bool> updateFullName(String fullName);

  Future<void> refreshProfile();

  Future<void> signOut();

  void clearMessages();
}

/// Fallback implementation used when Supabase could not be initialized (e.g.
/// isolated widget tests without [AuthScope]).
class UnconfiguredAuthService extends AuthService {
  @override
  bool get isConfigured => false;

  @override
  bool get isLoading => false;

  @override
  UserProfile? get profile => null;

  @override
  String? get errorMessage => null;

  @override
  String? get infoMessage => null;

  @override
  void clearMessages() {}

  @override
  Future<void> refreshProfile() async {}

  @override
  Future<bool> signIn({required String email, required String password}) async =>
      false;

  @override
  Future<void> signOut() async {}

  @override
  Future<({bool success, bool needsEmailConfirmation})> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async =>
      (success: false, needsEmailConfirmation: false);

  @override
  Future<bool> updateFullName(String fullName) async => false;
}

/// Live Supabase Email/Password Auth + `public.profiles` service.
///
/// Matches the project's live `/auth/v1/settings`: only Email/Password auth
/// is enabled (all OAuth/social providers such as Google are disabled).
class SupabaseAuthService extends AuthService {
  final SupabaseClient _client;
  StreamSubscription<AuthState>? _sub;

  bool _isLoading = false;
  UserProfile? _profile;
  String? _errorMessage;
  String? _infoMessage;

  SupabaseAuthService(this._client) {
    _sub = _client.auth.onAuthStateChange.listen((data) {
      final user = data.session?.user;
      if (user == null) {
        if (_profile != null) {
          _profile = null;
          notifyListeners();
        }
      } else {
        _loadProfileForUser(user);
      }
    });

    final currentUser = _client.auth.currentUser;
    if (currentUser != null) {
      _loadProfileForUser(currentUser);
    }
  }

  @override
  bool get isConfigured => true;

  @override
  bool get isLoading => _isLoading;

  @override
  UserProfile? get profile => _profile;

  @override
  String? get errorMessage => _errorMessage;

  @override
  String? get infoMessage => _infoMessage;

  @override
  void clearMessages() {
    if (_errorMessage != null || _infoMessage != null) {
      _errorMessage = null;
      _infoMessage = null;
      notifyListeners();
    }
  }

  Future<void> _loadProfileForUser(User user) async {
    try {
      final row = await _client
          .from('profiles')
          .select('id, full_name, role, created_at, updated_at')
          .eq('id', user.id)
          .maybeSingle();

      final metaName = (user.userMetadata?['full_name'] as String?) ?? '';
      if (row != null) {
        _profile = UserProfile(
          id: user.id,
          email: user.email ?? '',
          fullName: (row['full_name'] as String?)?.trim().isNotEmpty == true
              ? (row['full_name'] as String).trim()
              : metaName,
          role: (row['role'] as String?) ?? 'student',
          createdAt: row['created_at'] == null
              ? null
              : DateTime.tryParse(row['created_at'] as String),
          updatedAt: row['updated_at'] == null
              ? null
              : DateTime.tryParse(row['updated_at'] as String),
        );
      } else {
        _profile = UserProfile(
          id: user.id,
          email: user.email ?? '',
          fullName: metaName,
          role: 'student',
        );
      }
    } catch (_) {
      // Keep authenticated session usable even if profile fetch hits a transient error.
      _profile ??= UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: (user.userMetadata?['full_name'] as String?) ?? '',
        role: 'student',
      );
    }
    notifyListeners();
  }

  @override
  Future<void> refreshProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      _profile = null;
      notifyListeners();
      return;
    }
    await _loadProfileForUser(user);
  }

  @override
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = res.user;
      if (user == null) {
        _errorMessage = 'Unable to sign in. Please check your credentials.';
        return false;
      }
      await _loadProfileForUser(user);
      _infoMessage = 'Signed in successfully.';
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Network error. Please check your connection and try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  Future<({bool success, bool needsEmailConfirmation})> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      if (res.session != null && res.user != null) {
        await _loadProfileForUser(res.user!);
        _infoMessage = 'Account created and signed in.';
        return (success: true, needsEmailConfirmation: false);
      }
      _infoMessage =
          'Registration successful! Check your email to confirm your account before signing in.';
      return (success: true, needsEmailConfirmation: true);
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return (success: false, needsEmailConfirmation: false);
    } catch (_) {
      _errorMessage = 'Network error. Please check your connection and try again.';
      return (success: false, needsEmailConfirmation: false);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  Future<bool> updateFullName(String fullName) async {
    final current = _profile;
    if (current == null) return false;
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Name cannot be empty.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      // Only update `full_name` (never `role`) to respect Supabase RLS column grants.
      await _client
          .from('profiles')
          .update({'full_name': trimmed})
          .eq('id', current.id);

      _profile = current.copyWith(fullName: trimmed, updatedAt: DateTime.now());
      _infoMessage = 'Profile updated.';
      return true;
    } on PostgrestException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Could not update profile. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _client.auth.signOut();
      _profile = null;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not sign out. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// Inherited scope exposing the live [AuthService] to descendant widgets.
class AuthScope extends InheritedNotifier<AuthService> {
  const AuthScope({
    super.key,
    required AuthService service,
    required super.child,
  }) : super(notifier: service);

  static AuthService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope found in widget tree.');
    return scope!.notifier!;
  }

  static AuthService? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;
  }
}
