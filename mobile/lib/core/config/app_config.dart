/// Runtime configuration injected at build/run time via `--dart-define`.
/// Never store API keys or secrets in mobile source code.
class AppConfig {
  const AppConfig._();

  static const String appName = 'FitLife AI';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
