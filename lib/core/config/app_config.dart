/// Central runtime configuration.
///
/// The API base URL is injected at build/run time so the same code works
/// against a local Laragon server, the Android emulator, or production:
///
/// ```bash
/// # Android emulator reaching the host machine's Laravel server
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
/// # Physical device on the same Wi-Fi (host LAN IP)
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
/// # Production
/// flutter build apk --dart-define=API_BASE_URL=https://api.example.com/api
/// ```
abstract final class AppConfig {
  static const String appName = 'يد بيد للسائقين';

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://ydan-biad-backend.onrender.com/api',
  );

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  /// `true` in debug builds; enables HTTP logging.
  static const bool enableHttpLogging = bool.fromEnvironment(
    'HTTP_LOGGING',
    defaultValue: true,
  );
}
