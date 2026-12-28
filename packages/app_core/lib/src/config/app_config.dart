/// Build-time configuration, injected with
/// `--dart-define-from-file=config/<env>.json`.
///
/// Keep secrets out of these files: anything compiled into the app can be
/// extracted from the APK.
class AppConfig {
  const AppConfig({
    required this.env,
    required this.appName,
    required this.apiBaseUrl,
    this.googleServerClientId = '',
  });

  /// Reads values compiled in via `--dart-define` / `--dart-define-from-file`.
  factory AppConfig.fromEnvironment() => const AppConfig(
    env: String.fromEnvironment('APP_ENV', defaultValue: 'dev'),
    appName: String.fromEnvironment('APP_NAME', defaultValue: 'App'),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
    googleServerClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
  );

  final String env;
  final String appName;
  final String apiBaseUrl;

  /// The server's Google *Web* OAuth client ID (public, not a secret). Empty
  /// turns Google sign-in off.
  final String googleServerClientId;

  bool get isProd => env == 'prod';
  bool get isDev => env == 'dev';

  /// Throws early with a clear message instead of failing on first request.
  void validate() {
    if (apiBaseUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL is not set. Run with '
        '--dart-define-from-file=config/dev.json',
      );
    }
  }
}
