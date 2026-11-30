import '../utils/result.dart';

/// Base contract for a single-purpose use case.
/// [P] is `NoParams` when the use case takes no input.
abstract interface class UseCase<T, P> {
  Future<Result<T>> call(P params);
}

abstract interface class SyncUseCase<T, P> {
  Result<T> call(P params);
}

class NoParams {
  const NoParams();
}
