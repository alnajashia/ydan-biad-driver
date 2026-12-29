/// Keys for local storage. Sensitive values (tokens) live in secure
/// storage; everything else lives in SharedPreferences.
abstract final class StorageKeys {
  // Secure storage (flutter_secure_storage)
  static const String accessToken = 'auth.access_token';
  static const String refreshToken = 'auth.refresh_token';

  /// The trip OTP (one code per trip) for [tripId], kept in the
  /// platform secure store — it is the code the driver shows at the
  /// source handover and again at the destination receipt.
  static String tripOtp(Object tripId) => 'trip.otp.$tripId';

  // SharedPreferences
  static const String themeMode = 'settings.theme_mode';
  static const String localeCode = 'settings.locale_code';
  static const String onboardingDone = 'app.onboarding_done';
  static const String cachedUser = 'cache.current_user';
  static const String cachedUserAt = 'cache.current_user_at';

  /// Unified reference payload (GET /api/reference) + its ETag.
  static const String cachedReference = 'cache.reference';

  // Offline copies of the driver's live reads (raw JSON + time).
  static const String cachedTrips = 'cache.driver_trips';
  static String cachedTrip(Object kind, Object id) =>
      'cache.driver_trip.$kind.$id';
  static const String cachedVehicles = 'cache.driver_vehicles';
  static const String cachedBranches = 'cache.branches';
}
