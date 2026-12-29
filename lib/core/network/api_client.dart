import 'package:dio/dio.dart';

/// Transport contract used by every remote data source.
/// Implementations throw typed `AppException`s — never raw Dio errors.
/// A conditional GET answered 304 (ETag unchanged): the cached
/// copy stays in force, there is no body to parse.
class ApiNotModified {
  const ApiNotModified();
}

abstract interface class ApiClient {
  /// [headers] ride along verbatim (e.g. `If-None-Match` for the
  /// reference payload); a 304 answer returns [ApiNotModified].
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  });

  /// [idempotencyKey]: explicit Idempotency-Key for a creation POST;
  /// when omitted, the implementation mints/reuses one per submission
  /// for backend-protected creation endpoints.
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  });

  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  });

  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  });

  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  });

  /// Multipart upload (identity images, attachments) with progress.
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  });
}
