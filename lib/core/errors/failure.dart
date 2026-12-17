import 'package:equatable/equatable.dart';

/// User-facing error type returned by repositories via `Result`.
/// [message] is always a safe, display-ready string in the
/// current UI language (Arabic by default).
class Failure extends Equatable {
  const Failure(this.message, {this.fieldErrors = const {}});

  final String message;
  final Map<String, List<String>> fieldErrors;

  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  List<Object?> get props => [message, fieldErrors];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.fieldErrors});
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
