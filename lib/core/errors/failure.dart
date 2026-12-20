import 'package:equatable/equatable.dart';

/// User-facing error type returned by repositories via `Result`.
/// [message] is always a safe, display-ready string in the
/// current UI language (Arabic by default).
class Failure extends Equatable {
  const Failure(
    this.message, {
    this.fieldErrors = const {},
    this.retryAfterSeconds,
  });

  final String message;
  final Map<String, List<String>> fieldErrors;

  /// On HTTP 429: how many seconds the backend says to wait
  /// before retrying. The login / forgot-password screens count
  /// this down live with the submit button disabled.
  final int? retryAfterSeconds;

  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  List<Object?> get props => [message, fieldErrors, retryAfterSeconds];
}

class ServerFailure extends Failure {
  const ServerFailure(
    super.message, {
    super.fieldErrors,
    super.retryAfterSeconds,
  });
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}
