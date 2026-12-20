/// Parsed form of a Laravel error response:
///
/// ```json
/// { "message": "The given data was invalid.",
///   "errors": { "phone": ["The phone field is required."] } }
/// ```
class ErrorModel {
  const ErrorModel({
    required this.statusCode,
    required this.message,
    this.fieldErrors = const {},
    this.code,
    this.retryAfterSeconds,
  });

  final int statusCode;
  final String message;

  /// Field name -> validation messages (Laravel 422 responses).
  final Map<String, List<String>> fieldErrors;

  /// Machine-readable error code when the backend sends one
  /// (e.g. `too_many_attempts` on HTTP 429).
  final String? code;

  /// How long the backend says to wait before retrying, in
  /// seconds (HTTP 429 `retry_after_seconds`, or the
  /// `Retry-After` header). Null when the backend did not say.
  final int? retryAfterSeconds;

  factory ErrorModel.fromResponse(
    int statusCode,
    Object? data, {
    int? retryAfterSeconds,
  }) {
    if (data is Map<String, dynamic>) {
      final errors = <String, List<String>>{};
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((key, value) {
          if (value is List) {
            errors[key.toString()] = value.map((e) => e.toString()).toList();
          } else if (value != null) {
            errors[key.toString()] = [value.toString()];
          }
        });
      }
      return ErrorModel(
        statusCode: statusCode,
        message: data['message']?.toString() ?? '',
        fieldErrors: errors,
        code: data['code']?.toString(),
        // The body's own duration wins over the header fallback.
        retryAfterSeconds:
            _parseSeconds(data['retry_after_seconds']) ?? retryAfterSeconds,
      );
    }
    return ErrorModel(
      statusCode: statusCode,
      message: data?.toString() ?? '',
      retryAfterSeconds: retryAfterSeconds,
    );
  }

  /// A positive whole number of seconds, or null for anything
  /// else (missing, zero, negative, non-numeric).
  static int? _parseSeconds(Object? value) {
    final seconds = switch (value) {
      num n => n.toInt(),
      String s => int.tryParse(s.trim()),
      _ => null,
    };
    return (seconds != null && seconds > 0) ? seconds : null;
  }

  /// First validation message for [field], if any.
  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  bool get hasFieldErrors => fieldErrors.isNotEmpty;

  @override
  String toString() => 'ErrorModel($statusCode, $message)';
}
