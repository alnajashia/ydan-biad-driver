import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/api_keys.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/auth_session.dart';
import '../../../../core/utils/app_validators.dart';
import '../../domain/entities/app_user.dart';
import '../models/user_model.dart';

/// Talks to the Laravel auth endpoints through the core [ApiClient].
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._client);
  final ApiClient _client;

  /// POST /login → flat `{user, access_token, refresh_token, ...}`.
  Future<AuthSession> login({
    required String phone,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.login,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
        UserKeys.password: password,
      },
    );
    return AuthSession.fromJson(_asMap(response));
  }

  /// POST /auth/forgot-password {phone} → `{message}`. Public:
  /// the backend stores a reset code and texts it by SMS.
  Future<String?> forgotPassword({required String phone}) async {
    final response = await _client.post(
      ApiEndpoints.forgotPassword,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
      },
    );
    return _messageOf(response);
  }

  /// POST /auth/reset-password {phone, code, new_password,
  /// new_password_confirmation} → `{message}`. Public; a wrong or
  /// expired code surfaces as a validation failure with the
  /// backend's field errors.
  Future<String?> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.resetPassword,
      public: true,
      data: {
        UserKeys.phone: AppValidators.normalizeYemeniPhone(phone) ?? phone,
        UserKeys.code: code.trim(),
        UserKeys.newPassword: password,
        UserKeys.newPasswordConfirmation: password,
      },
    );
    return _messageOf(response);
  }

  /// POST /me/password {current_password, new_password,
  /// new_password_confirmation} → `{message}`. Authenticated; a wrong
  /// current password surfaces as a field error on
  /// `current_password`.
  Future<String?> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    final response = await _client.post(
      ApiEndpoints.changePassword,
      data: {
        UserKeys.currentPassword: currentPassword,
        UserKeys.newPassword: password,
        UserKeys.newPasswordConfirmation: password,
      },
    );
    return _messageOf(response);
  }

  /// The backend's display message, when the response carries one.
  String? _messageOf(Object? response) {
    if (response is Map) {
      final message = response[AuthKeys.message];
      if (message is String && message.trim().isNotEmpty) return message;
    }
    return null;
  }

  /// POST /logout — revokes the current token server-side.
  Future<void> logout() async {
    await _client.post(ApiEndpoints.logout);
  }

  /// GET /user → `UserResource` wrapped in `{"data": {...}}`.
  Future<AppUser> currentUser() async {
    final response = await _client.get(ApiEndpoints.currentUser);
    final map = _asMap(response);
    final data = map['data'];
    final userJson = data is Map ? data : map;
    return UserModel.fromJson(Map<String, dynamic>.from(userJson));
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }
}
