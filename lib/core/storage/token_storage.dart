import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';
import '../errors/exceptions.dart';

/// Sanctum tokens, kept in the platform secure store — never in
/// SharedPreferences and never logged.
class TokenStorage {
  TokenStorage(this._storage);
  final FlutterSecureStorage _storage;

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    try {
      await _storage.write(key: StorageKeys.accessToken, value: accessToken);
      if (refreshToken != null) {
        await _storage.write(
          key: StorageKeys.refreshToken,
          value: refreshToken,
        );
      }
    } catch (_) {
      throw const CacheException('Failed to persist session tokens');
    }
  }

  Future<String?> get accessToken =>
      _storage.read(key: StorageKeys.accessToken);

  Future<String?> get refreshToken =>
      _storage.read(key: StorageKeys.refreshToken);

  Future<bool> get hasSession async => (await accessToken) != null;

  Future<void> clear() async {
    await _storage.delete(key: StorageKeys.accessToken);
    await _storage.delete(key: StorageKeys.refreshToken);
  }
}
