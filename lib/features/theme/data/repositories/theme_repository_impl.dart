import 'package:flutter/material.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/cache_helper.dart';
import '../../domain/repositories/theme_repository.dart';

class ThemeRepositoryImpl implements ThemeRepository {
  ThemeRepositoryImpl(this._cache);
  final CacheHelper _cache;

  @override
  Future<ThemeMode> loadThemeMode() async {
    return switch (_cache.getString(StorageKeys.themeMode)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) {
    return _cache.setString(StorageKeys.themeMode, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }
}
