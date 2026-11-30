import 'package:flutter/material.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/theme_repository.dart';

class SaveThemeModeUseCase implements UseCase<bool, ThemeMode> {
  SaveThemeModeUseCase(this._repository);
  final ThemeRepository _repository;

  @override
  Future<Result<bool>> call(ThemeMode mode) async {
    try {
      await _repository.saveThemeMode(mode);
      return const Success(true);
    } catch (_) {
      return const ResultFailure(CacheFailure('تعذر حفظ إعدادات المظهر'));
    }
  }
}
