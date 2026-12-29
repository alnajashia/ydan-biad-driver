import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_info.dart';
import '../../../core/storage/cache_helper.dart';
import 'data/datasources/driver_remote_data_source.dart';
import 'data/datasources/trip_otp_store.dart';
import 'data/repositories/driver_repository_impl.dart';
import 'domain/entities/driver_trip.dart';
import 'domain/repositories/driver_repository.dart';
import 'presentation/cubit/trip_details_cubit.dart';
import 'presentation/cubit/trips_cubit.dart';
import 'presentation/cubit/vehicles_cubit.dart';

/// Home (driver) feature registrations (called from `main`).
/// Skips the repository when tests already registered a fake.
void registerHomeDependencies(GetIt sl) {
  if (!sl.isRegistered<DriverRepository>()) {
    sl.registerLazySingleton(
      () => DriverRemoteDataSource(sl<ApiClient>(), sl<CacheHelper>()),
    );
    sl.registerLazySingleton<DriverRepository>(
      () => DriverRepositoryImpl(sl(), sl<NetworkInfo>()),
    );
  }
  if (!sl.isRegistered<TripOtpStore>()) {
    sl.registerLazySingleton<TripOtpStore>(() => TripOtpStore(sl()));
  }
  sl.registerFactory(() => TripsCubit(sl()));
  sl.registerFactory(() => VehiclesCubit(sl()));
  sl.registerFactoryParam<TripDetailsCubit, int, TripKind>(
    (tripId, kind) => TripDetailsCubit(sl(), tripId, sl(), kind: kind),
  );
}
