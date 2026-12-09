import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import 'data/datasources/notifications_remote_data_source.dart';
import 'data/repositories/notifications_repository_impl.dart';
import 'domain/repositories/notifications_repository.dart';
import 'presentation/cubit/notifications_cubit.dart';

/// Notifications feature registrations (called from `main`).
/// Skips the repository when tests already registered a fake.
void registerNotificationsDependencies(GetIt sl) {
  if (!sl.isRegistered<NotificationsRepository>()) {
    sl.registerLazySingleton(
      () => NotificationsRemoteDataSource(sl<ApiClient>()),
    );
    sl.registerLazySingleton<NotificationsRepository>(
      () => NotificationsRepositoryImpl(sl()),
    );
  }
  sl.registerFactory(() => NotificationsCubit(sl()));
}
