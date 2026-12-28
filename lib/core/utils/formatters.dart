/// Display formatters (Arabic-first UI).
abstract final class Formatters {
  /// `777123456` -> `777 123 456`
  static String yemeniPhone(String digits) {
    final d = digits.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length != 9) return digits;
    return '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
  }

  /// `1500` -> `1,500 ر.ي`
  static String money(num amount, {String currency = 'ر.ي'}) {
    final isNegative = amount < 0;
    final raw = amount.abs().toStringAsFixed(amount % 1 == 0 ? 0 : 2);
    final parts = raw.split('.');
    final grouped = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    final formatted = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
    return '${isNegative ? '-' : ''}$formatted $currency';
  }

  /// Defensive decimal parse: Laravel `decimal(10,2)` columns can
  /// arrive as JSON strings (`"6.80"`) as well as numbers. Anything
  /// unparseable / non-finite is null, never a crash or invented 0.
  static double? decimal(Object? v) {
    final parsed = switch (v) {
      num n => n.toDouble(),
      String s => double.tryParse(
        s.contains('.')
            ? s.trim().replaceAll(',', '')
            : s.trim().replaceAll(',', '.'),
      ),
      _ => null,
    };
    return (parsed == null || !parsed.isFinite) ? null : parsed;
  }

  /// Defensive int parse for ids/counts arriving as strings.
  static int? integer(Object? v) {
    final parsed = decimal(v);
    return parsed?.round();
  }

  /// A real, positive weight/capacity, or null. Zero/negative is
  /// «not weighed / not specified», never shown as 0 كجم.
  static double? positiveWeight(Object? v) {
    final parsed = decimal(v);
    return (parsed == null || parsed <= 0) ? null : parsed;
  }

  /// Up to 2 decimal places (the DB precision), trailing zeros
  /// trimmed: `2`, `6.8`, `6.85` — never rounded to 1dp.
  static String weightKg(double value) {
    var text = value.toStringAsFixed(2);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      text = text.replaceFirst(RegExp(r'\.$'), '');
    }
    return '$text كجم';
  }

  /// «لم يوزن بعد» while unknown; otherwise the real weight.
  static String weightText(double? value) =>
      value == null || value <= 0 ? 'لم يوزن بعد' : weightKg(value);

  /// Arabic count label: 1 singular («شحنة واحدة»), 2 dual
  /// («شحنتان»), 0 and 3+ numeral + plural («3 شحنات»). [many],
  /// when given, is the 11+ form («11 دقيقة») for units whose
  /// established usage keeps the singular there (time waits).
  /// Callers embedding the label as a sentence object pass the
  /// accusative forms («طردين» after «تم استلام»).
  static String arabicCount(
    int count, {
    required String one,
    required String two,
    required String plural,
    String? many,
  }) => switch (count) {
    1 => one,
    2 => two,
    >= 11 when many != null => '$count $many',
    _ => '$count $plural',
  };

  static String shipments(int count) =>
      arabicCount(count, one: 'شحنة واحدة', two: 'شحنتان', plural: 'شحنات');

  static String tasks(int count) =>
      arabicCount(count, one: 'مهمة واحدة', two: 'مهمتان', plural: 'مهام');

  static String parcels(int count) =>
      arabicCount(count, one: 'طرد واحد', two: 'طردان', plural: 'طرود');

  static String trips(int count) =>
      arabicCount(count, one: 'رحلة واحدة', two: 'رحلتان', plural: 'رحلات');

  static String notifications(int count) =>
      arabicCount(count, one: 'إشعار واحد', two: 'إشعاران', plural: 'إشعارات');

  static String vehicles(int count) =>
      arabicCount(count, one: 'مركبة واحدة', two: 'مركبتان', plural: 'مركبات');

  /// ISO-8601 / `yyyy-MM-dd HH:mm:ss` -> `28/11/2026`
  static String date(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(parsed.day)}/${two(parsed.month)}/${parsed.year}';
  }
}
