import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/shell.dart';
import 'services/auth_service.dart';
import 'services/tflite_service.dart';
import 'state/app_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark),
  );
  final state = AppState();
  await state.load();

  AuthService authService;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
      authService = SupabaseAuthService(Supabase.instance.client);
    } catch (_) {
      authService = UnconfiguredAuthService();
    }
  } else {
    authService = UnconfiguredAuthService();
  }

  // Keep the greeting name synchronized with the live Supabase profile.
  void syncName() {
    state.setUserName(authService.profile?.firstName ?? 'Learner');
  }

  syncName();
  authService.addListener(syncName);

  runApp(
    AuthScope(
      service: authService,
      child: TfliteServiceScope(
        service: LiveTfliteService(),
        child: AidlApp(state: state),
      ),
    ),
  );
}

class AidlApp extends StatelessWidget {
  final AppState state;
  const AidlApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final app = AppScope(
      state: state,
      child: MaterialApp(
        title: 'AI-DL Virtual Lab',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const AppShell(),
      ),
    );
    Widget result = app;
    if (TfliteServiceScope.maybeOf(context) == null) {
      result = _OwnedTfliteScope(child: result);
    }
    if (AuthScope.maybeOf(context) == null) {
      result = _OwnedAuthScope(child: result);
    }
    return result;
  }
}

class _OwnedTfliteScope extends StatefulWidget {
  final Widget child;
  const _OwnedTfliteScope({required this.child});

  @override
  State<_OwnedTfliteScope> createState() => _OwnedTfliteScopeState();
}

class _OwnedTfliteScopeState extends State<_OwnedTfliteScope> {
  late final LiveTfliteService _service = LiveTfliteService();

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TfliteServiceScope(service: _service, child: widget.child);
  }
}

class _OwnedAuthScope extends StatefulWidget {
  final Widget child;
  const _OwnedAuthScope({required this.child});

  @override
  State<_OwnedAuthScope> createState() => _OwnedAuthScopeState();
}

class _OwnedAuthScopeState extends State<_OwnedAuthScope> {
  late final AuthService _service = UnconfiguredAuthService();

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(service: _service, child: widget.child);
  }
}
