import 'dart:developer' as developer;

/// Minimal logger over `dart:developer` — no third-party dependency,
/// and silent-by-default in profile builds when [enabled] is false.
abstract final class AppLogger {
  static bool enabled = true;

  static void info(String message) => _log(message, level: 800);
  static void debug(String message) => _log(message, level: 500);
  static void warning(String message) => _log(message, level: 900);

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (!enabled) return;
    developer.log(
      message,
      name: 'App',
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void _log(String message, {required int level}) {
    if (!enabled) return;
    developer.log(message, name: 'App', level: level);
  }
}
