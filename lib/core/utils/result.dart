import '../errors/failure.dart';

/// Repository return type: either a [Success] value or a [Failure].
/// Forces every caller to handle the error path explicitly.
sealed class Result<T> {
  const Result();

  R fold<R>(
    R Function(Failure failure) onFailure,
    R Function(T value) onSuccess,
  ) => switch (this) {
    Success<T>(:final value) => onSuccess(value),
    ResultFailure<T>(:final failure) => onFailure(failure),
  };

  bool get isSuccess => this is Success<T>;
  T? get valueOrNull => switch (this) {
    Success<T>(:final value) => value,
    _ => null,
  };
  Failure? get failureOrNull => switch (this) {
    ResultFailure<T>(:final failure) => failure,
    _ => null,
  };
}

class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

class ResultFailure<T> extends Result<T> {
  const ResultFailure(this.failure);
  final Failure failure;
}
