class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.sentryDsn,
    required this.appEnv,
    required this.privacyUrl,
    required this.deleteUrl,
    required this.supportEmail,
  });

  factory AppConfig.fromEnvironment() {
    const config = AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      sentryDsn: String.fromEnvironment('SENTRY_DSN'),
      appEnv: String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
      privacyUrl: String.fromEnvironment('PRIVACY_URL'),
      deleteUrl: String.fromEnvironment('DELETE_URL'),
      supportEmail: String.fromEnvironment('SUPPORT_EMAIL'),
    );
    if (config.supabaseUrl.contains('your-project')) {
      throw StateError(
        'SUPABASE_URL is a placeholder. Provide real SUPABASE_URL via --dart-define-from-file.',
      );
    }
    return config;
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String sentryDsn;
  final String appEnv;
  final String privacyUrl;
  final String deleteUrl;
  final String supportEmail;

  bool get sentryEnabled => sentryDsn.isNotEmpty;
  bool get isDev => appEnv == 'dev';
}
