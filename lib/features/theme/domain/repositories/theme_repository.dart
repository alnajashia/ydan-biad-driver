import 'package:flutter/material.dart';

/// Persists the user's theme-mode preference. The app has exactly one
/// brand theme (orange/turquoise, Almarai) in light and dark variants —
/// this repository only stores WHICH of them is active.
abstract interface class ThemeRepository {
  Future<ThemeMode> loadThemeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}
