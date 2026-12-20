import 'error_model.dart';

/// Base type for every exception thrown by the data layer.
/// Repositories convert these into [Failure]s — the UI never sees them.
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The server answered with a non-2xx status; [errorModel] carries the
/// parsed Laravel payload (message + per-field validation errors).
class ServerException extends AppException {
  ServerException(this.errorModel) : super(errorModel.message);
  final ErrorModel errorModel;
  int get statusCode => errorModel.statusCode;
}

class UnauthorizedException extends ServerException {
  UnauthorizedException(super.errorModel);
}

class ForbiddenException extends ServerException {
  ForbiddenException(super.errorModel);
}

class NotFoundException extends ServerException {
  NotFoundException(super.errorModel);
}

class ValidationException extends ServerException {
  ValidationException(super.errorModel);
}

class ConflictException extends ServerException {
  ConflictException(super.errorModel);
}

/// HTTP 429 — too many attempts for this phone. The backend
/// answers `code: too_many_attempts`, an Arabic message naming
/// the wait, `retry_after_seconds` and a `Retry-After` header;
/// the screens count the wait down instead of retrying early.
class TooManyRequestsException extends ServerException {
  TooManyRequestsException(super.errorModel);
}

/// No internet connection (checked locally or a socket-level failure).
class NoInternetException extends AppException {
  const NoInternetException() : super('No internet connection');
}

class RequestTimeoutException extends AppException {
  const RequestTimeoutException() : super('Request timed out');
}

class RequestCancelledException extends AppException {
  const RequestCancelledException() : super('Request cancelled');
}

/// Local cache / storage failure.
class CacheException extends AppException {
  const CacheException(super.message);
}
