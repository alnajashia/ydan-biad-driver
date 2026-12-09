import '../../../../core/utils/result.dart';
import '../entities/app_user.dart';

/// The auth contract the presentation layer depends on. The data
/// layer implements it against the Laravel backend.
abstract interface class AuthRepository {
  /// POST /login — flat session response; tokens are persisted
  /// by the repository, the user is returned.
  ///
  /// Role guard: this app is driver-only. A successful backend
  /// login whose user is not an active driver is refused here —
  /// nothing is persisted and an honest failure is returned.
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  });

  /// POST /logout (best effort) + clears the local session.
  Future<Result<void>> logout();

  /// The user from a previous session, if tokens still exist:
  /// cached copy first, refreshed from GET /user when possible.
  Future<Result<AppUser?>> restoreSession();
}
