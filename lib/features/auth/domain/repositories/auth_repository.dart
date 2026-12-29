import '../../../../core/offline/cached_data.dart';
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

  /// POST /auth/forgot-password {phone} — public. Asks the backend
  /// to store a reset code for the account and text it by SMS.
  /// Returns the backend's display message when it sends one.
  Future<Result<String?>> forgotPassword({required String phone});

  /// POST /auth/reset-password {phone, code, new_password,
  /// new_password_confirmation} — public. Sets a new password using
  /// the SMS code from [forgotPassword]; no session is created,
  /// the user signs in with the new password afterwards.
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  });

  /// POST /me/password {current_password, new_password,
  /// new_password_confirmation} — authenticated. The signed-in user
  /// changes their own password; personal data itself is managed
  /// by the administration and is not editable in this app.
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  });

  /// POST /logout (best effort) + clears the local session.
  Future<Result<void>> logout();

  /// The user from a previous session, if tokens still exist:
  /// refreshed from GET /me when possible; offline the cached
  /// account is served marked stale (with its fetch time).
  Future<Result<CachedData<AppUser>?>> restoreSession();
}
