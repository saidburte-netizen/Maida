class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.sentryDsn,
    required this.appEnv,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      sentryDsn: String.fromEnvironment('SENTRY_DSN'),
      appEnv: String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
    );
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String sentryDsn;
  final String appEnv;

  bool get sentryEnabled => sentryDsn.isNotEmpty;
  bool get isDev => appEnv == 'dev';
}
