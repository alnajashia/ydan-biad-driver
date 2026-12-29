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
    'حدث خطأ، حاول لاحقاً.',
    'Something went wrong. Please try again later.',
  );

  static String get network => ErrorMessageLocale.pick(
    'لا يوجد اتصال بالإنترنت، تحقق من الشبكة وحاول مجدداً.',
    'No internet connection. Please check your network and try again.',
  );

  static String get timeout => ErrorMessageLocale.pick(
    'انتهت مهلة الاتصال، حاول مجدداً.',
    'The connection timed out. Please try again.',
  );

  static String get cancelled =>
      ErrorMessageLocale.pick('تم إلغاء الطلب.', 'The request was cancelled.');

  static String get cache => ErrorMessageLocale.pick(
    'حدث خطأ، حاول مجدداً.',
    'Something went wrong. Please try again.',
  );

  static String get unexpected => ErrorMessageLocale.pick(
    'حدث خطأ غير متوقع، حاول مجدداً.',
    'An unexpected error occurred. Please try again.',
  );

  static String get accountBlocked => ErrorMessageLocale.pick(
    'حسابك محظور مؤقتاً، تواصل مع مدير النظام.',
    'Your account is blocked. Please contact the system administrator.',
  );

  static String get maintenance => ErrorMessageLocale.pick(
    'الخدمة متوقفة مؤقتاً، انتظر قليلاً ثم حاول مجدداً.',
    'The service is temporarily unavailable. Please wait a little and try again.',
  );

  static String get badRequest => ErrorMessageLocale.pick(
    'تعذر تنفيذ هذا الطلب بصيغته الحالية، حدّث الصفحة وحاول مجدداً.',
    'This request could not be completed as sent. Please refresh and try again.',
  );

  static String get payloadTooLarge => ErrorMessageLocale.pick(
    'الملف أو البيانات المرسلة كبيرة جداً، قلّل الحجم وحاول مجدداً.',
    'The file or data sent is too large. Please reduce its size and try again.',
  );

  static String get secureConnection => ErrorMessageLocale.pick(
    'تعذر إنشاء اتصال آمن، تحقق من تاريخ ووقت هاتفك وحاول مجدداً.',
    'A secure connection could not be established. '
        'Please check your phone date and time and try again.',
  );

  static String _waitText(int seconds) {
    if (ErrorMessageLocale.isEnglish) {
      if (seconds < 60) {
        return seconds == 1 ? '1 second' : '$seconds seconds';
      }
      final minutes = (seconds / 60).ceil();
      return minutes == 1 ? '1 minute' : '$minutes minutes';
    }
    if (seconds < 60) {
      return switch (seconds) {
        1 => 'ثانية واحدة',
        2 => 'ثانيتين',
        >= 3 && <= 10 => '$seconds ثوانٍ',
        _ => '$seconds ثانية',
      };
    }
    final minutes = (seconds / 60).ceil();
    return switch (minutes) {
      1 => 'دقيقة واحدة',
      2 => 'دقيقتين',
      >= 3 && <= 10 => '$minutes دقائق',
      _ => '$minutes دقيقة',
    };
  }

  /// Rate-limit text naming the real wait the backend asked for.
  static String tooManyRequestsAfter(int seconds) => ErrorMessageLocale.pick(
    'محاولات كثيرة في وقت قصير، انتظر ${_waitText(seconds)} ثم حاول مجدداً.',
    'Too many attempts in a short time. Please wait '
        '${_waitText(seconds)} and try again.',
  );

  /// Code-resend text naming the real wait the backend asked for.
  static String waitBeforeNewCode(int? seconds) =>
      (seconds != null && seconds > 0)
      ? ErrorMessageLocale.pick(
          'طلبت رمزاً قبل قليل، انتظر ${_waitText(seconds)} ثم اطلب رمزاً جديداً.',
          'You requested a code recently. Please wait '
              '${_waitText(seconds)} before requesting a new code.',
        )
      : ErrorMessageLocale.pick(
          'طلبت رمزاً قبل قليل، انتظر قليلاً ثم اطلب رمزاً جديداً.',
          'You requested a code recently. Please wait a little '
              'before requesting a new code.',
        );

  /// Arabic text for a known English backend message, or null.
  ///
  /// The backend writes its known refusals (wrong code, shipment
  /// already assigned/delivered/cancelled, trip state conflicts,
  /// duplicates, suspended/blocked account, ...) in English.
  /// Dropping them for a generic fallback would hide the real
  /// reason from an Arabic user, so each known text is translated
  /// here instead. Order matters: specific texts come first.
  static String? knownBackendArabic(String raw) {
    final lower = raw.trim().toLowerCase();
    const table = <(String, String)>[
      ('current password is incorrect', 'كلمة المرور الحالية غير صحيحة.'),
      ('current password is invalid', 'كلمة المرور الحالية غير صحيحة.'),
      ('credentials are incorrect', 'رقم الهاتف أو كلمة المرور غير صحيحة'),
      ('invalid credentials', 'رقم الهاتف أو كلمة المرور غير صحيحة'),
      (
        'phone number or password is incorrect',
        'رقم الهاتف أو كلمة المرور غير صحيحة',
      ),
      ('password is incorrect', 'رقم الهاتف أو كلمة المرور غير صحيحة'),
      ('password is invalid', 'رقم الهاتف أو كلمة المرور غير صحيحة'),
      ('account is blocked', 'حسابك محظور مؤقتاً، تواصل مع مدير النظام.'),
      ('account is locked', 'حسابك مقفل مؤقتاً، تواصل مع مدير النظام.'),
      ('account is suspended', 'حسابك موقوف، تواصل مع مدير النظام'),
      ('account has been suspended', 'حسابك موقوف، تواصل مع مدير النظام'),
      ('account is disabled', 'حسابك موقوف، تواصل مع مدير النظام'),
      ('account has been disabled', 'حسابك موقوف، تواصل مع مدير النظام'),
      ('account is deactivated', 'حسابك موقوف، تواصل مع مدير النظام'),
      (
        'account is not active',
        'حسابك غير مفعّل بعد. تواصل مع الإدارة لتفعيل الحساب.',
      ),
      ('refresh token is invalid', 'انتهت الجلسة، سجّل الدخول مجدداً.'),
      (
        'phone number has not been verified',
        'لم يتم تأكيد رقم الهاتف بعد، أكمل تأكيد الرقم أولاً.',
      ),
      (
        'phone number is already registered',
        'رقم الهاتف مسجل مسبقاً، سجّل الدخول أو استخدم رقماً آخر.',
      ),
      (
        'wait before requesting a new code',
        'طلبت رمزاً قبل قليل، انتظر قليلاً ثم اطلب رمزاً جديداً.',
      ),
      (
        'too many incorrect attempts',
        'حاولت مرات كثيرة برمز غير صحيح، اطلب رمزاً جديداً وحاول مجدداً.',
      ),
      (
        'verification code is expired or not requested',
        'انتهت صلاحية رمز التحقق أو لم يُطلب بعد، اطلب رمزاً جديداً.',
      ),
      (
        'verification code is invalid or expired',
        'رمز التحقق غير صحيح أو انتهت صلاحيته، اطلب رمزاً جديداً وحاول مجدداً.',
      ),
      (
        'verification code is invalid',
        'رمز التحقق غير صحيح، تأكد من الرمز وحاول مجدداً.',
      ),
      (
        'verification code is incorrect',
        'رمز التحقق غير صحيح، تأكد من الرمز وحاول مجدداً.',
      ),
      (
        'code is invalid or expired',
        'الرمز غير صحيح أو انتهت صلاحيته، اطلب رمزاً جديداً وحاول مجدداً.',
      ),
      ('code is invalid', 'الرمز غير صحيح، تأكد من الرمز وحاول مجدداً.'),
      ('code is incorrect', 'الرمز غير صحيح، تأكد من الرمز وحاول مجدداً.'),
      (
        'shipment is not awaiting pickup',
        'هذه الشحنة ليست عند المرسل الآن، حدّث القائمة لترى حالتها الحالية.',
      ),
      (
        'shipment is not awaiting delivery',
        'هذه الشحنة ليست جاهزة للتسليم الآن، حدّث القائمة لترى حالتها الحالية.',
      ),
      ('shipment is already assigned', 'هذه الشحنة مُسندة إلى رحلة مسبقاً.'),
      ('already assigned to a trip', 'هذه الشحنة مُسندة إلى رحلة مسبقاً.'),
      ('already been delivered', 'تم تسليم هذه الشحنة مسبقاً.'),
      ('already delivered', 'تم تسليم هذه الشحنة مسبقاً.'),
      ('already been cancelled', 'هذه الشحنة ملغاة مسبقاً.'),
      ('already been canceled', 'هذه الشحنة ملغاة مسبقاً.'),
      ('already cancelled', 'هذه الشحنة ملغاة مسبقاً.'),
      ('already canceled', 'هذه الشحنة ملغاة مسبقاً.'),
      ('shipment is on hold', 'هذه الشحنة معلقة حالياً، تواصل مع الفرع.'),
      (
        'only a scheduled or in-progress trip can be put on hold',
        'لا يمكن تعليق هذه الرحلة الآن، حدّث القائمة لترى حالتها الحالية.',
      ),
      (
        'only an on-hold trip can be resumed',
        'لا يمكن استئناف هذه الرحلة لأنها ليست معلقة الآن، حدّث القائمة.',
      ),
      ('trip is on hold', 'هذه الرحلة معلقة حالياً.'),
      (
        'only a current task can be put on hold',
        'لا يمكن تعليق هذه المهمة الآن، حدّث القائمة لترى حالتها الحالية.',
      ),
      (
        'only an on-hold task can be resumed',
        'لا يمكن استئناف هذه المهمة لأنها ليست معلقة الآن، حدّث القائمة.',
      ),
      ('task is on hold', 'هذه المهمة معلقة حالياً.'),
      (
        'not at the trip source branch',
        'هذه الشحنة ليست في فرع انطلاق الرحلة.',
      ),
      (
        'not in a shippable status',
        'حالة هذه الشحنة الحالية لا تسمح بإسنادها إلى رحلة.',
      ),
      (
        'only a scheduled trip can depart',
        'لا يمكن بدء هذه الرحلة لأنها ليست في حالة «لم تُنجز» الآن، حدّث القائمة.',
      ),
      (
        'only a scheduled trip can be cancelled',
        'لا يمكن إلغاء هذه الرحلة لأنها لم تعد في حالة «لم تُنجز».',
      ),
      (
        'only a scheduled trip can be updated',
        'لا يمكن تعديل هذه الرحلة لأنها لم تعد في حالة «لم تُنجز».',
      ),
      (
        'only a scheduled or cancelled trip can be deleted',
        'لا يمكن حذف هذه الرحلة إلا إذا كانت «لم تُنجز» أو ملغاة.',
      ),
      (
        'only an in-progress trip can arrive',
        'لا يمكن إنهاء هذه الرحلة لأنها ليست «قيد الإنجاز» الآن، حدّث القائمة.',
      ),
      (
        'only a departed trip can be handed over',
        'لا يمكن تسليم هذه الرحلة قبل انطلاقها.',
      ),
      ('already handed over', 'تم تسليم هذه الرحلة إلى السائق مسبقاً.'),
      (
        'only be assigned to a scheduled trip',
        'لا يمكن إضافة الشحنات إلا إلى رحلة «لم تُنجز».',
      ),
      (
        'only be removed from a scheduled trip',
        'لا يمكن إزالة الشحنات إلا من رحلة «لم تُنجز».',
      ),
      (
        'destination branch must differ',
        'فرع التسليم يجب أن يختلف عن فرع الإرسال.',
      ),
      ('must be a courier', 'المستخدم المُسند يجب أن يكون موصّلاً.'),
      ('must hold the driver role', 'المستخدم المُسند يجب أن يكون سائقاً.'),
      (
        'vehicle does not belong to the assigned driver',
        'هذه السيارة لا تخص السائق المُسند إلى الرحلة.',
      ),
      ('selected vehicle is invalid', 'السيارة المختارة غير صالحة.'),
      ('already been confirmed', 'تم تأكيد هذا التحويل مسبقاً.'),
      (
        'only a shipment held at the branch can be received',
        'لا يمكن استلام هذه الشحنة في المخزن إلا وهي موجودة في الفرع.',
      ),
      (
        'only a shipment held at the branch can be transferred',
        'لا يمكن تحويل هذه الشحنة إلى المخزن إلا وهي موجودة في الفرع.',
      ),
      (
        'already has a pending warehouse transfer',
        'لهذه الشحنة تحويل مخزن قيد الانتظار مسبقاً.',
      ),
      (
        'home delivery can only be requested once',
        'لا يمكن طلب التوصيل إلى المنزل إلا بعد وصول الشحنة إلى فرع التسليم.',
      ),
      (
        'no active home delivery request',
        'لا يوجد طلب توصيل إلى المنزل قيد التنفيذ لهذه الشحنة.',
      ),
      (
        'address does not belong to this customer',
        'العنوان المختار لا يخص هذا العميل.',
      ),
      (
        'district does not belong to the selected city',
        'المديرية المختارة لا تتبع المدينة المختارة.',
      ),
      (
        'already have a pending request for this parcel type',
        'لديك طلب قيد الانتظار لهذا النوع من الطرود مسبقاً.',
      ),
      ('already been reviewed', 'تمت مراجعة هذا الطلب مسبقاً.'),
      (
        'assigned to an active trip and cannot be deleted',
        'هذه السيارة مُسندة إلى رحلة قيد الإنجاز ولا يمكن حذفها.',
      ),
      (
        'cannot delete a branch',
        'لا يمكن حذف فرع ما زال مرتبطاً بموظفين أو شحنات.',
      ),
      (
        'cannot delete a city',
        'لا يمكن حذف مدينة ما زالت مرتبطة بمديريات أو فروع.',
      ),
      ('holiday already exists', 'توجد عطلة مسجلة في هذا التاريخ مسبقاً.'),
      ('at least one shipment is required', 'اختر شحنة واحدة على الأقل.'),
      ('this action is unauthorized', 'غير مصرّح لك بتنفيذ هذه العملية.'),
      ('shipment not found', 'هذه الشحنة غير موجودة.'),
      ('trip not found', 'هذه الرحلة غير موجودة.'),
      (
        'too many attempts',
        'محاولات كثيرة في وقت قصير، انتظر دقيقة ثم حاول مجدداً.',
      ),
      (
        'too many requests',
        'محاولات كثيرة في وقت قصير، انتظر دقيقة ثم حاول مجدداً.',
      ),
      ('already exists', 'هذا العنصر موجود مسبقاً.'),
      ('already been taken', 'هذه القيمة مستخدمة مسبقاً.'),
      ('internal server error', 'حدث خطأ، حاول لاحقاً.'),
      ('server error', 'حدث خطأ، حاول لاحقاً.'),
      ('database', 'حدث خطأ، حاول لاحقاً.'),
      ('sqlstate', 'حدث خطأ، حاول لاحقاً.'),
      (
        'service unavailable',
        'الخدمة متوقفة مؤقتاً، انتظر قليلاً ثم حاول مجدداً.',
      ),
      ('under maintenance', 'الخدمة متوقفة مؤقتاً للصيانة، حاول لاحقاً.'),
    ];
    for (final (needle, arabic) in table) {
      if (lower.contains(needle)) return arabic;
    }
    return null;
  }

  static final RegExp _arabic = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]',
  );
  static final RegExp _latin = RegExp(r'[A-Za-z]');

  static bool hasArabic(String text) => _arabic.hasMatch(text);

  /// Internal wording that must never reach the user (Ahmed,
  /// 2026-12-29): no backend / database / table / server mentions,
  /// plain words only.
  static final RegExp _internalWording = RegExp(
    r'خادم|السيرفر|قاعدة\s*(ال)?بيانات|باك\s*إند|باكند|'
    r'\b(server|backend|database|sqlstate|sql|table)\b',
    caseSensitive: false,
  );

  static bool hasInternalWording(String text) =>
      _internalWording.hasMatch(text);

  /// [text] with internal mentions replaced by plain wording, for
  /// system-written texts shown as-is (notifications). The rest of
  /// the text — codes, prices, names — is untouched.
  static String plainWording(String text) {
    return text
        .replaceAll(RegExp(r'قاعدة\s*(ال)?بيانات'), 'النظام')
        .replaceAll(RegExp(r'الخادم|خادم|السيرفر|باك\s*إند|باكند'), 'النظام')
        .replaceAll(RegExp(r'\b(Database|Backend|Server)\b'), 'System')
        .replaceAll(
          RegExp(r'\b(database|backend|server)\b', caseSensitive: false),
          'system',
        );
  }

  /// The backend [raw] message when it is written in the UI's
  /// language (shown as-is), otherwise null so the caller falls
  /// back to a localized text. HTML error pages never pass, and
  /// neither does a message naming internal parts (server /
  /// database / table): the plain fallback is shown instead.
  static String? backendInUiLanguage(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty || text.startsWith('<')) return null;
    // Null, not a translation: the caller's status-specific plain
    // fallback (e.g. 503 «الخدمة متوقفة مؤقتاً») must still win.
    if (hasInternalWording(text)) return null;
    if (ErrorMessageLocale.isEnglish) {
      return (_latin.hasMatch(text) && !hasArabic(text)) ? text : null;
    }
    if (hasArabic(text)) return text;
    // A known English backend refusal is translated, never dropped
    // for a generic fallback that hides the real reason.
    return knownBackendArabic(text);
  }

  /// Localized stand-in for a backend validation message that is
  /// written in the other language, per field.
  static String fieldFallback(String field, String rawMessage) {
    final lower = rawMessage.toLowerCase();
    final required = lower.contains('required') || rawMessage.contains('مطلوب');
    final known = knownBackendArabic(rawMessage);
    if (known != null && !ErrorMessageLocale.isEnglish) return known;
    if (lower.contains('taken') ||
        lower.contains('unique') ||
        lower.contains('already registered')) {
      return field == 'phone'
          ? ErrorMessageLocale.pick(
              'رقم الهاتف مسجل مسبقاً، سجّل الدخول أو استخدم رقماً آخر.',
              'This phone number is already registered.',
            )
          : ErrorMessageLocale.pick(
              'هذه القيمة مستخدمة مسبقاً، اختر قيمة أخرى.',
              'This value is already in use.',
            );
    }
    if (lower.contains('confirmation') &&
        (lower.contains('match') || lower.contains('same'))) {
      return ErrorMessageLocale.pick(
        'كلمتا المرور غير متطابقتين، تأكد منهما وحاول مجدداً.',
        'The passwords do not match.',
      );
    }
    if (lower.contains('at least') || lower.contains('minimum')) {
      return ErrorMessageLocale.pick(
        'القيمة المدخلة أقصر من المطلوب، أكملها وحاول مجدداً.',
        'The value entered is shorter than required.',
      );
    }
    if (lower.contains('must be a number') || lower.contains('numeric')) {
      return ErrorMessageLocale.pick(
        'أدخل أرقاماً فقط في هذا الحقل.',
        'Enter numbers only in this field.',
      );
    }
    if (lower.contains('selected') && lower.contains('invalid')) {
      return ErrorMessageLocale.pick(
        'الاختيار الحالي غير صالح، اختر قيمة أخرى.',
        'The current selection is invalid, please choose another.',
      );
    }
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
