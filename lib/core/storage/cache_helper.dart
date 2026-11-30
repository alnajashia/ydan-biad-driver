import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../errors/exceptions.dart';

/// Typed wrapper over SharedPreferences for non-sensitive values
/// (settings, flags, small JSON caches). Tokens belong in TokenStorage.
class CacheHelper {
  CacheHelper(this._prefs);
  final SharedPreferences _prefs;

  static Future<CacheHelper> create() async =>
      CacheHelper(await SharedPreferences.getInstance());

  String? getString(String key) => _prefs.getString(key);
  bool? getBool(String key) => _prefs.getBool(key);
  int? getInt(String key) => _prefs.getInt(key);

  Future<void> setString(String key, String value) =>
      _guard(() => _prefs.setString(key, value));
  Future<void> setBool(String key, bool value) =>
      _guard(() => _prefs.setBool(key, value));
  Future<void> setInt(String key, int value) =>
      _guard(() => _prefs.setInt(key, value));

  Future<void> setJson(String key, Map<String, dynamic> json) =>
      setString(key, jsonEncode(json));

  Map<String, dynamic>? getJson(String key) {
    final raw = getString(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  bool contains(String key) => _prefs.containsKey(key);
  Future<void> remove(String key) => _guard(() => _prefs.remove(key));
  Future<void> clear() => _guard(_prefs.clear);

  Future<void> _guard(Future<bool> Function() op) async {
    try {
      await op();
    } catch (_) {
      throw const CacheException('Local storage write failed');
    }
  }
}
