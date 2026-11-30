import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/load_theme_mode_usecase.dart';
import '../../domain/usecases/save_theme_mode_usecase.dart';

/// Holds the active [ThemeMode] (system / light / dark) for the single
/// brand theme defined in `core/theme`.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._loadThemeMode, this._saveThemeMode)
    : super(ThemeMode.system);

  final LoadThemeModeUseCase _loadThemeMode;
  final SaveThemeModeUseCase _saveThemeMode;

  Future<void> load() async {
    final result = await _loadThemeMode(const NoParams());
    result.fold((_) {}, emit);
  }

  Future<void> setMode(ThemeMode mode) async {
    emit(mode);
    await _saveThemeMode(mode);
  }
}
