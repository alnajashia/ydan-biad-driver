import 'package:dio/dio.dart';

import 'error_model.dart';
import 'exceptions.dart';

/// Converts any [DioException] into a typed [AppException].
/// Callers in the data layer only ever `catch (e) { throw mapDioError(e); }`.
AppException mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const RequestTimeoutException();
    case DioExceptionType.cancel:
      return const RequestCancelledException();
    case DioExceptionType.connectionError:
      return const NoInternetException();
    case DioExceptionType.badCertificate:
      return ServerException(
        ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
      );
    case DioExceptionType.badResponse:
    case DioExceptionType.unknown:
      final response = e.response;
      if (response == null) return const NoInternetException();
      final model = ErrorModel.fromResponse(
        response.statusCode ?? 0,
        response.data,
        // HTTP 429: the wait duration may arrive only as the
        // `Retry-After` header (whole seconds) when the body
        // carries no `retry_after_seconds`.
        retryAfterSeconds: int.tryParse(
          response.headers.value('retry-after')?.trim() ?? '',
        ),
      );
      return switch (response.statusCode) {
        401 => UnauthorizedException(model),
        403 => ForbiddenException(model),
        404 => NotFoundException(model),
        409 => ConflictException(model),
        422 => ValidationException(model),
        429 => TooManyRequestsException(model),
        _ => ServerException(model),
      };
  }
}
