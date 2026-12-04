import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/shell.dart';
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
  runApp(TfliteServiceScope(service: LiveTfliteService(), child: AidlApp(state: state)));
}

class AidlApp extends StatelessWidget {
  final AppState state;
  const AidlApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final app = AppScope(
      state: state,
      child: MaterialApp(title: 'AI-DL Virtual Lab', debugShowCheckedModeBanner: false, theme: buildTheme(), home: const AppShell()),
    );
    if (TfliteServiceScope.maybeOf(context) != null) {
      return app;
    }
    return _OwnedTfliteScope(child: app);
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
