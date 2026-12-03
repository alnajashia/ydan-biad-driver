import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/cache_helper.dart';
import '../../../core/storage/token_storage.dart';
import 'data/datasources/auth_local_data_source.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/usecases/login_usecase.dart';
import 'domain/usecases/logout_usecase.dart';
import 'domain/usecases/restore_session_usecase.dart';
import 'presentation/cubit/auth_cubit.dart';

/// Auth feature registrations (called from `main`).
///
/// The repository registration is skipped when one is already
/// registered — tests register a fake [AuthRepository] first and
/// still get the real use cases + cubit on top of it.
void registerAuthDependencies(GetIt sl) {
  if (!sl.isRegistered<AuthRepository>()) {
    sl.registerLazySingleton(() => AuthRemoteDataSource(sl<ApiClient>()));
    sl.registerLazySingleton(
      () => AuthLocalDataSource(sl<TokenStorage>(), sl<CacheHelper>()),
    );
    sl.registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(sl(), sl()),
    );
  }
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => RestoreSessionUseCase(sl()));
  sl.registerFactory(() => AuthCubit(sl(), sl(), sl()));
}
