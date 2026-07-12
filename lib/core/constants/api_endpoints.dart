/// Backend endpoints. The app only ever calls our own Supabase backend —
/// never a third-party API directly, and no secret ever lives here.
/// The anon key and URL are public-by-design Supabase client values injected
/// at build time; all privileged keys live in Edge Function env vars only.
abstract final class ApiEndpoints {
  /// Supabase project URL, injected via --dart-define=SUPABASE_URL=...
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase anon (publishable) key, via --dart-define=SUPABASE_ANON_KEY=...
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Whether real backend configuration was provided at build time.
  /// When false the app runs fully against mock implementations.
  static const hasBackendConfig =
      supabaseUrl.length > 0 && supabaseAnonKey.length > 0;

  static const functionsBase = '$supabaseUrl/functions/v1';

  static const analyzeLetter = '$functionsBase/analyze-letter';
  static const draftReply = '$functionsBase/draft-reply';
  static const linkCase = '$functionsBase/link-case';
}
