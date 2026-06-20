/// Supabase connection settings.
///
/// Replace these placeholders with the values from your Supabase project:
///   Project Settings -> API -> Project URL and anon/public key.
///
/// For real apps, prefer passing these at build time with --dart-define
/// instead of hard-coding them. Example:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR-PROJECT.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR-ANON-KEY',
  );

  /// Web OAuth client id for Google sign-in (from Google Cloud console).
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: 'YOUR-GOOGLE-WEB-CLIENT-ID.apps.googleusercontent.com',
  );
}
