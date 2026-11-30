/// Keys for local storage. Sensitive values (tokens) live in secure
/// storage; everything else lives in SharedPreferences.
abstract final class StorageKeys {
  // Secure storage (flutter_secure_storage)
  static const String accessToken = 'auth.access_token';
  static const String refreshToken = 'auth.refresh_token';

  // SharedPreferences
  static const String themeMode = 'settings.theme_mode';
  static const String localeCode = 'settings.locale_code';
  static const String onboardingDone = 'app.onboarding_done';
  static const String cachedUser = 'cache.current_user';
}
