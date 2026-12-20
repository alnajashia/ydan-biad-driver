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

  /// Machine-readable backend error code, when the payload has one.
  final String? code;

  /// Seconds the user must wait before retrying (rate limit /
  /// code resend), from the payload or the `Retry-After` header.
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
      int? parseSeconds(Object? value) => switch (value) {
        int v => v,
        num v => v.toInt(),
        String v => int.tryParse(v),
        _ => null,
      };
      return ErrorModel(
        statusCode: statusCode,
        message: data['message']?.toString() ?? '',
        fieldErrors: errors,
        code: (data['code'] ?? data['error_code'])?.toString(),
        retryAfterSeconds:
            parseSeconds(data['retry_after_seconds'] ?? data['retry_after']) ??
            retryAfterSeconds,
      );
    }
    return ErrorModel(
      statusCode: statusCode,
      message: data?.toString() ?? '',
      retryAfterSeconds: retryAfterSeconds,
    );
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
