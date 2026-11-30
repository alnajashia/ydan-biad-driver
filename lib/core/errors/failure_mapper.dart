import 'exceptions.dart';
import 'failure.dart';

/// Converts data-layer [AppException]s into UI-ready Arabic [Failure]s.
/// A server-provided Arabic message is kept as-is; technical messages
/// are replaced with a friendly Arabic fallback per error kind.
Failure mapExceptionToFailure(Object error) {
  if (error is Failure) return error;
  if (error is ValidationException) {
    return ServerFailure(
      error.errorModel.message.isNotEmpty
          ? error.errorModel.message
          : 'البيانات المدخلة غير صحيحة، راجع الحقول وحاول مجدداً.',
      fieldErrors: error.errorModel.fieldErrors,
    );
  }
  if (error is UnauthorizedException) {
    return const UnauthorizedFailure('انتهت الجلسة، سجّل الدخول مجدداً.');
  }
  if (error is ForbiddenException) {
    return const ServerFailure('غير مصرّح لك بتنفيذ هذه العملية.');
  }
  if (error is NotFoundException) {
    return const ServerFailure('العنصر المطلوب غير موجود.');
  }
  if (error is ConflictException) {
    return const ServerFailure(
      'حدث تعارض في البيانات، حدّث الصفحة وحاول مجدداً.',
    );
  }
  if (error is TooManyRequestsException) {
    return const ServerFailure(
      'محاولات كثيرة في وقت قصير، انتظر دقيقة ثم حاول مجدداً.',
    );
  }
  if (error is ServerException) {
    final msg = error.errorModel.message;
    return ServerFailure(
      msg.isNotEmpty ? msg : 'حدث خطأ في الخادم، حاول لاحقاً.',
    );
  }
  if (error is NoInternetException) {
    return const NetworkFailure(
      'لا يوجد اتصال بالإنترنت، تحقق من الشبكة وحاول مجدداً.',
    );
  }
  if (error is RequestTimeoutException) {
    return const NetworkFailure('انتهت مهلة الاتصال بالخادم، حاول مجدداً.');
  }
  if (error is CacheException) {
    return CacheFailure('حدث خطأ في التخزين المحلي.');
  }
  return const ServerFailure('حدث خطأ غير متوقع، حاول مجدداً.');
}
