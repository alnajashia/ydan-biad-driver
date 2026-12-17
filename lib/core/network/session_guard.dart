/// Mid-session account-suspension guard.
///
/// If any authenticated API request comes back saying the account
/// is suspended / not active (the backend's account-active
/// middleware answers 403, e.g. `account_suspended`,
/// "This account is not active." or «حسابك موقوف…»), the app must
/// not stay on stuck screens: the session is cleared and the user
/// is taken back to the login screen with «تم إيقاف حسابك».
///
/// The shared interceptors detect that response and call
/// [notifyAccountSuspended]; the app shell registers
/// [onAccountSuspended] once (pop to the first route + force the
/// auth gate to the login screen). Login itself is a public
/// request and is handled by the login error mapping instead, so
/// its more specific message is preserved.
abstract final class SessionGuard {
  /// Registered by the app shell; clears the cached user, pops
  /// pushed routes and shows the login screen with the suspended
  /// notice.
  static Future<void> Function()? onAccountSuspended;

  static bool _handling = false;
  static bool _latched = false;

  /// Runs the registered handler once per suspension, so a burst
  /// of parallel (or interceptor-chained) requests failing
  /// together cannot stack logouts / navigations. The latch is
  /// cleared by the next successful login / session restore.
  static Future<void> notifyAccountSuspended() async {
    if (_handling || _latched) return;
    _handling = true;
    _latched = true;
    try {
      await onAccountSuspended?.call();
    } finally {
      _handling = false;
    }
  }

  /// Re-arms the guard after a successful login or a restored
  /// authenticated session.
  static void reset() => _latched = false;

  /// Whether a suspension has been handled and not yet re-armed
  /// by a successful login / session restore. Session restore
  /// checks this so a suspended account never falls back to the
  /// cached user, and the auth gate keeps the suspended notice.
  static bool get isLatched => _latched;

  /// Whether an API error response means "this account is
  /// suspended / not active".
  ///
  /// An explicit machine code (`account_suspended` /
  /// `account_not_active`, in `code`, `error_code`, `status` or a
  /// nested `error` object) matches at any status. Message
  /// matching is limited to 401/403 — the statuses the backend
  /// uses for a refused session — and requires the message to be
  /// about the account, so an ordinary permission refusal or a
  /// validation message never signs the user out.
  static bool isAccountSuspendedResponse({
    required int? statusCode,
    required Object? data,
  }) {
    final texts = <String>[];
    void collect(Object? value) {
      if (value is String) {
        texts.add(value);
      } else if (value is Map) {
        for (final entry in value.entries) {
          final key = entry.key.toString().toLowerCase();
          final raw = entry.value;
          if ((key == 'code' || key == 'error_code' || key == 'status') &&
              raw is String &&
              _suspendedCodes.contains(raw.trim().toLowerCase())) {
            texts.add('account_suspended');
          }
          collect(raw);
        }
      } else if (value is List) {
        for (final item in value) {
          collect(item);
        }
      }
    }

    collect(data);
    if (texts.any((text) => text == 'account_suspended')) return true;
    if (statusCode != 401 && statusCode != 403) return false;

    for (final text in texts) {
      final lower = text.toLowerCase();
      if (lower.contains('account_suspended') ||
          lower.contains('account_not_active') ||
          lower.contains('account is suspended') ||
          lower.contains('account has been suspended') ||
          lower.contains('account is not active') ||
          lower.contains('account not active') ||
          lower.contains('account is inactive') ||
          lower.contains('account has been deactivated')) {
        return true;
      }
      final aboutAccount = text.contains('حساب');
      final suspendedArabic =
          text.contains('موقوف') ||
          text.contains('تم إيقاف') ||
          text.contains('غير مفعّل') ||
          text.contains('غير مفعل') ||
          text.contains('بانتظار تأكيد');
      if (aboutAccount && suspendedArabic) return true;
    }
    return false;
  }

  static const _suspendedCodes = {
    'account_suspended',
    'account_not_active',
    'account_inactive',
    'suspended',
  };
}
