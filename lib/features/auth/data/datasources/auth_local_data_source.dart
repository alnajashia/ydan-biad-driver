import 'dart:convert';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/network/auth_session.dart';
import '../../../../core/storage/cache_helper.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/app_user.dart';
import '../models/user_model.dart';

/// Everything auth keeps on the device: Sanctum tokens in secure
/// storage, the cached user in preferences.
class AuthLocalDataSource {
  const AuthLocalDataSource(this._tokens, this._cache);

  final TokenStorage _tokens;
  final CacheHelper _cache;

  Future<void> saveSession(AuthSession session) async {
    await _tokens.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _cache.setString(
      StorageKeys.cachedUser,
      jsonEncode(session.userJson),
    );
    await _cache.setString(
      StorageKeys.cachedUserAt,
      DateTime.now().toIso8601String(),
    );
  }

  Future<void> saveUser(AppUser user) async {
    await _cache.setString(
      StorageKeys.cachedUser,
      jsonEncode(UserModel.toJson(user)),
    );
    await _cache.setString(
      StorageKeys.cachedUserAt,
      DateTime.now().toIso8601String(),
    );
  }

  /// When the cached account was last fetched live, if known.
  DateTime? get cachedUserAt =>
      DateTime.tryParse(_cache.getString(StorageKeys.cachedUserAt) ?? '');

  AppUser? get cachedUser {
    final raw = _cache.getString(StorageKeys.cachedUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return UserModel.fromJson(decoded);
      if (decoded is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<bool> get hasSession => _tokens.hasSession;

  Future<void> clearSession() async {
    await _tokens.clear();
    await _cache.remove(StorageKeys.cachedUser);
    await _cache.remove(StorageKeys.cachedUserAt);
  }
}
