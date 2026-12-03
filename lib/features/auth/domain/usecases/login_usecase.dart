import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  const LoginParams({required this.phone, required this.password});
  final String phone;
  final String password;
}

/// Signs in with phone + password (POST /login).
class LoginUseCase implements UseCase<AppUser, LoginParams> {
  const LoginUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Result<AppUser>> call(LoginParams params) =>
      _repository.login(phone: params.phone, password: params.password);
}
