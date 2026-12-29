import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/offline/cached_data.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._local);

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async {
    try {
      final session = await _remote.login(phone: phone, password: password);
      final user = UserModel.fromJson(session.userJson);

      // Driver-only guard: a valid backend login is not enough —
      // the account must belong to a driver and be active. Nothing
      // is persisted when the guard refuses the sign-in.
      if (user.role != UserRole.driver) {
        return ResultFailure(
          ServerFailure(
            ErrorMessageLocale.pick(
              'هذا التطبيق مخصص للسائقين فقط. حسابك ليس حساب سائق.',
              'This app is for drivers only. Your account is not a driver account.',
            ),
          ),
        );
      }
      if (user.status != UserStatus.active) {
        return ResultFailure(
          ServerFailure(
            user.status == UserStatus.suspended
                ? ErrorMessages.accountSuspended
                : ErrorMessages.accountNotActive,
          ),
        );
      }

      await _local.saveSession(session);
      final cached = _local.cachedUser;
      if (cached == null) {
        return ResultFailure(ServerFailure(ErrorMessages.unexpected));
      }
      return Success(cached);
    } catch (e) {
      return ResultFailure(mapLoginExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    try {
      return Success(await _remote.forgotPassword(phone: phone));
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    try {
      return Success(
        await _remote.resetPassword(
          phone: phone,
          code: code,
          password: password,
        ),
      );
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    try {
      return Success(
        await _remote.changePassword(
          currentPassword: currentPassword,
          password: password,
        ),
      );
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      if (await _local.hasSession) {
        try {
          await _remote.logout();
        } catch (_) {
          // Best effort: a dead network must not trap the user
          // in a session they asked to end.
        }
      }
    } finally {
      await _local.clearSession();
    }
    return const Success(null);
  }

  @override
  Future<Result<CachedData<AppUser>?>> restoreSession() async {
    bool hasSession;
    try {
      hasSession = await _local.hasSession;
    } catch (_) {
      // Secure storage unavailable (e.g. keystore failure): treat
      // as signed out rather than trapping the app on a splash.
      hasSession = false;
    }
    if (!hasSession) return const Success(null);
    final cached = _local.cachedUser;
    // A cached non-driver (or no longer active) user must not
    // reopen the shell — the app is driver-only.
    if (cached != null &&
        (cached.role != UserRole.driver ||
            cached.status != UserStatus.active)) {
      await _local.clearSession();
      return const Success(null);
    }
    try {
      final fresh = await _remote.currentUser();
      if (fresh.role != UserRole.driver || fresh.status != UserStatus.active) {
        await _local.clearSession();
        return const Success(null);
      }
      await _local.saveUser(fresh);
      return Success(CachedData.fresh(fresh));
    } catch (_) {
      // Offline or expired beyond refresh: fall back to the
      // cached account (marked stale with its fetch time) so the
      // app still opens into the shell; the refresh interceptor
      // handles token renewal on real calls.
      return Success(
        cached == null
            ? null
            : CachedData.stale(cached, fetchedAt: _local.cachedUserAt),
      );
    }
  }
}
