import '../../../../core/errors/failure.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/utils/result.dart';
import 'package:flutter/material.dart';

import '../repositories/theme_repository.dart';

class LoadThemeModeUseCase implements UseCase<ThemeMode, NoParams> {
  LoadThemeModeUseCase(this._repository);
  final ThemeRepository _repository;

  @override
  Future<Result<ThemeMode>> call(NoParams params) async {
    try {
      return Success(await _repository.loadThemeMode());
    } catch (_) {
      return const ResultFailure(CacheFailure('تعذر تحميل إعدادات المظهر'));
    }
  }
}
