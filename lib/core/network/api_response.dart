/// Helpers for the two shapes the Laravel backend returns:
/// plain resources (`{...}` / `{"data": {...}}`) and paginated lists.
abstract final class ApiResponse {
  /// Unwraps `{"data": X}` when present, otherwise returns the body as-is.
  static Object? unwrapData(Object? body) {
    if (body is Map<String, dynamic> && body.containsKey('data')) {
      return body['data'];
    }
    return body;
  }

  static Map<String, dynamic> asMap(Object? body) {
    final data = unwrapData(body);
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  static List<dynamic> asList(Object? body) {
    final data = unwrapData(body);
    if (data is List) return data;
    return const [];
  }
}
