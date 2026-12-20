/// UI-language holder and localized texts for API / login errors.
///
/// Arabic is the default UI language; the app shell sets
/// [ErrorMessageLocale.languageCode] whenever the locale changes
/// (the driver app is Arabic-only, so it simply keeps the default).
/// The same value is sent as `Accept-Language` so the backend
/// answers in the UI's language, and it decides here whether a
/// backend message may be shown as-is: a message written in the
/// other language is NEVER shown raw — a localized fallback is
/// used instead.
abstract final class ErrorMessageLocale {
  static String languageCode = 'ar';

  static bool get isEnglish => languageCode == 'en';

  static String pick(String arabic, String english) =>
      isEnglish ? english : arabic;
}

/// Display-ready error texts in the current UI language.
abstract final class ErrorMessages {
  /// One generic message for a wrong phone OR a wrong password —
  /// it never reveals which one failed (anti-enumeration).
  static String get invalidCredentials => ErrorMessageLocale.pick(
    'رقم الهاتف أو كلمة المرور غير صحيحة',
    'The phone number or password is incorrect.',
  );

  static String get accountSuspended => ErrorMessageLocale.pick(
    'حسابك موقوف، تواصل مع مدير النظام',
    'Your account is suspended. Please contact the system administrator.',
  );

  static String get accountPendingActivation => ErrorMessageLocale.pick(
    'حسابك بانتظار تأكيد مدير النظام. سنعلمك برسالة عند تأكيده، ثم يمكنك تسجيل الدخول.',
    'Your account is awaiting admin confirmation. We will notify you '
        'once it is confirmed, then you can log in.',
  );

  static String get accountNotActive => ErrorMessageLocale.pick(
    'حسابك غير مفعّل بعد. تواصل مع الإدارة لتفعيل الحساب.',
    'Your account is not active yet. Please contact the administration '
        'to activate it.',
  );

  /// Shown on the login screen when the account is suspended
  /// mid-session and the app signs the user out immediately.
  static String get accountSuspendedNotice => ErrorMessageLocale.pick(
    'تم إيقاف حسابك',
    'Your account has been suspended.',
  );

  static String get sessionExpired => ErrorMessageLocale.pick(
    'انتهت الجلسة، سجّل الدخول مجدداً.',
    'Your session has expired. Please log in again.',
  );

  static String get forbidden => ErrorMessageLocale.pick(
    'غير مصرّح لك بتنفيذ هذه العملية.',
    'You are not authorized to perform this action.',
  );

  static String get notFound => ErrorMessageLocale.pick(
    'العنصر المطلوب غير موجود.',
    'The requested item was not found.',
  );

  static String get conflict => ErrorMessageLocale.pick(
    'حدث تعارض في البيانات، حدّث الصفحة وحاول مجدداً.',
    'A data conflict occurred. Please refresh and try again.',
  );

  /// Live countdown label on a rate-limited submit button:
  /// «حاول بعد X ثانية», ticking down every second to zero.
  static String retryAfter(int seconds) => ErrorMessageLocale.pick(
    'حاول بعد $seconds ثانية',
    'Try again in $seconds seconds',
  );

  static String get tooManyRequests => ErrorMessageLocale.pick(
    'محاولات كثيرة في وقت قصير، انتظر دقيقة ثم حاول مجدداً.',
    'Too many attempts in a short time. Please wait a minute and try again.',
  );

  static String get validation => ErrorMessageLocale.pick(
    'البيانات المدخلة غير صحيحة، راجع الحقول وحاول مجدداً.',
    'The data you entered is invalid. Please check the fields and try again.',
  );

  static String get server => ErrorMessageLocale.pick(
    'حدث خطأ في الخادم، حاول لاحقاً.',
    'A server error occurred. Please try again later.',
  );

  static String get network => ErrorMessageLocale.pick(
    'لا يوجد اتصال بالإنترنت، تحقق من الشبكة وحاول مجدداً.',
    'No internet connection. Please check your network and try again.',
  );

  static String get timeout => ErrorMessageLocale.pick(
    'انتهت مهلة الاتصال بالخادم، حاول مجدداً.',
    'The connection to the server timed out. Please try again.',
  );

  static String get cancelled =>
      ErrorMessageLocale.pick('تم إلغاء الطلب.', 'The request was cancelled.');

  static String get cache => ErrorMessageLocale.pick(
    'حدث خطأ في التخزين المحلي.',
    'A local storage error occurred.',
  );

  static String get unexpected => ErrorMessageLocale.pick(
    'حدث خطأ غير متوقع، حاول مجدداً.',
    'An unexpected error occurred. Please try again.',
  );

  static final RegExp _arabic = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]',
  );
  static final RegExp _latin = RegExp(r'[A-Za-z]');

  static bool hasArabic(String text) => _arabic.hasMatch(text);

  /// The backend [raw] message when it is written in the UI's
  /// language (shown as-is), otherwise null so the caller falls
  /// back to a localized text. HTML error pages never pass.
  static String? backendInUiLanguage(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty || text.startsWith('<')) return null;
    if (ErrorMessageLocale.isEnglish) {
      return (_latin.hasMatch(text) && !hasArabic(text)) ? text : null;
    }
    return hasArabic(text) ? text : null;
  }

  /// Localized stand-in for a backend validation message that is
  /// written in the other language, per field.
  static String fieldFallback(String field, String rawMessage) {
    final lower = rawMessage.toLowerCase();
    final required = lower.contains('required') || rawMessage.contains('مطلوب');
    return switch (field) {
      'phone' =>
        required
            ? ErrorMessageLocale.pick(
                'رقم الهاتف مطلوب',
                'Phone number is required',
              )
            : ErrorMessageLocale.pick(
                'تحقق من رقم الهاتف المدخل',
                'Check the phone number you entered',
              ),
      'password' ||
      'password_confirmation' ||
      'new_password' ||
      'new_password_confirmation' ||
      'current_password' =>
        required
            ? ErrorMessageLocale.pick(
                'كلمة المرور مطلوبة',
                'Password is required',
              )
            : ErrorMessageLocale.pick(
                'تحقق من كلمة المرور المدخلة',
                'Check the password you entered',
              ),
      'code' || 'otp' =>
        required
            ? ErrorMessageLocale.pick(
                'رمز التحقق مطلوب',
                'Verification code is required',
              )
            : ErrorMessageLocale.pick(
                'تحقق من رمز التحقق المدخل',
                'Check the verification code you entered',
              ),
      _ =>
        required
            ? ErrorMessageLocale.pick(
                'هذا الحقل مطلوب',
                'This field is required',
              )
            : ErrorMessageLocale.pick(
                'قيمة غير صحيحة، تحقق من هذا الحقل',
                'Invalid value, please check this field',
              ),
    };
  }
}
