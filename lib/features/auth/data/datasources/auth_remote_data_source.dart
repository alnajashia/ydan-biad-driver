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

  /// GET /me → `{user: {..., current_location, availability_status,
  /// availability_label}}` (backend merged 2026-12-29). Falls back
  /// to the older GET /user only when /me is not served (404/405).
  /// Defensive unwrap: sibling `current_location` / availability
  /// keys beside the `user` object are merged into the user JSON
  /// so [UserModel.fromJson] sees them wherever they sit.
  Future<AppUser> currentUser() async {
    Object? response;
    try {
      response = await _client.get(ApiEndpoints.me);
    } on ServerException catch (e) {
      if (e.statusCode != 404 && e.statusCode != 405) rethrow;
      response = await _client.get(ApiEndpoints.currentUser);
    }
    return UserModel.fromJson(_unwrapUser(_asMap(response)));
  }

  Map<String, dynamic> _unwrapUser(Map<String, dynamic> map) {
    final data = map['data'];
    final root = data is Map ? Map<String, dynamic>.from(data) : map;
    final user = root[AuthKeys.user];
    final merged = user is Map
        ? Map<String, dynamic>.from(user)
        : Map<String, dynamic>.from(root);
    // Siblings at either level (beside `data`, or beside `user`).
    for (final source in [root, map]) {
      for (final key in const [
        UserKeys.currentLocation,
        UserKeys.availability,
        'availability_status',
        'availability_label',
        'driver',
        'employee',
        'profile',
      ]) {
        if (!merged.containsKey(key) && source.containsKey(key)) {
          merged[key] = source[key];
        }
      }
    }
    return merged;
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }
}
