/// Form validators returning Arabic messages, matching the backend
/// rules of ydan-biad (phone is the identity; Yemeni numbers are
/// 9 digits starting with 7 after normalizing +967 / leading 0).
abstract final class AppValidators {
  static String? required(String? value, {String field = 'هذا الحقل'}) {
    if (value == null || value.trim().isEmpty) return '$field مطلوب';
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'أدخل الاسم الكامل';
    if (v.length < 3) return 'الاسم قصير جداً';
    if (v.length > 255) return 'الاسم أطول من الحد المسموح (255 حرفاً)';
    return null;
  }

  static String? identityNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'أدخل رقم الهوية';
    if (v.length > 100) return 'رقم الهوية أطول من الحد المسموح (100 حرف)';
    return null;
  }

  /// Backend rule for identity images: image, max 5120 KB,
  /// mimes png/jpg/jpeg/webp. [sizeBytes] is the picked file's size.
  static String? identityImage({
    required String? fileName,
    required int? sizeBytes,
  }) {
    if (fileName == null || sizeBytes == null) return 'صورة الهوية مطلوبة';
    final ext = fileName.split('.').last.toLowerCase();
    if (!{'png', 'jpg', 'jpeg', 'webp'}.contains(ext)) {
      return 'صيغة الصورة غير مدعومة (png أو jpg أو webp فقط)';
    }
    if (sizeBytes > 5120 * 1024) return 'حجم الصورة أكبر من 5 ميجابايت';
    return null;
  }

  /// Normalizes a Yemeni phone to its canonical 9-digit form, or
  /// returns null when it cannot be a valid local number.
  static String? normalizeYemeniPhone(String input) {
    var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00967')) digits = digits.substring(5);
    if (digits.startsWith('967')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length != 9 || !digits.startsWith('7')) return null;
    return digits;
  }

  /// Exact plain cause for a bad phone number — never a generic
  /// "invalid" and never naming the country (the system is local
  /// by definition).
  static String? yemeniPhone(String? value) {
    if (value == null || value.trim().isEmpty) return 'أدخل رقم الهاتف';
    var digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00967')) digits = digits.substring(5);
    if (digits.startsWith('967')) digits = digits.substring(3);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.length < 9) return 'رقم الهاتف ناقص، يجب أن يكون 9 أرقام';
    if (digits.length > 9) return 'رقم الهاتف أطول من 9 أرقام';
    if (!digits.startsWith('7')) return 'رقم الهاتف يجب أن يبدأ بـ 7';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'أدخل كلمة المرور';
    if (value.length < 8) return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) return 'أكّد كلمة المرور';
    if (value != original) return 'كلمتا المرور غير متطابقتين';
    return null;
  }

  static String? otp(String? value, {int length = 6}) {
    if (value == null || value.trim().length != length) {
      return 'أدخل رمز التحقق المكوّن من $length أرقام';
    }
    if (!RegExp(r'^\d+$').hasMatch(value.trim())) return 'الرمز أرقام فقط';
    return null;
  }

  static String? positiveNumber(String? value, {String field = 'القيمة'}) {
    if (value == null || value.trim().isEmpty) return '$field مطلوبة';
    final n = num.tryParse(value.trim());
    if (n == null || n <= 0) return '$field يجب أن تكون رقماً أكبر من صفر';
    return null;
  }
}
