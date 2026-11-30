import 'package:get_it/get_it.dart';

import '../../core/storage/cache_helper.dart';
import 'data/repositories/theme_repository_impl.dart';
import 'domain/repositories/theme_repository.dart';
import 'domain/usecases/load_theme_mode_usecase.dart';
import 'domain/usecases/save_theme_mode_usecase.dart';
import 'presentation/cubit/theme_cubit.dart';

/// Registers the theme feature's dependencies. Called once from
/// `main()` after `Injection.init()`.
void registerThemeDependencies(GetIt sl) {
  sl.registerLazySingleton<ThemeRepository>(
    () => ThemeRepositoryImpl(sl<CacheHelper>()),
  );
  sl.registerLazySingleton(() => LoadThemeModeUseCase(sl()));
  sl.registerLazySingleton(() => SaveThemeModeUseCase(sl()));
  sl.registerFactory(() => ThemeCubit(sl(), sl()));
}
