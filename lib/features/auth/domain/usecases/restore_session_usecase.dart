import '../../../../core/offline/cached_data.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Restores the previous session at app start, if one exists.
class RestoreSessionUseCase implements UseCase<CachedData<AppUser>?, NoParams> {
  const RestoreSessionUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<CachedData<AppUser>?>> call(NoParams params) =>
      _repository.restoreSession();
}
