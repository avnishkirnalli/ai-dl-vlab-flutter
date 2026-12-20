/// Supabase client configuration for the shared AI-DL Virtual Lab project.
///
/// Values can be overridden at build/run time via:
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
///
/// Only the public publishable (anon) key is stored here — never a
/// service-role key. Access is enforced by Supabase Row Level Security (RLS).
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://cfzfjvalcotaquzcbxyn.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_rbun75SKfXfxnBmm5r0K_Q_A-04KfkH',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
