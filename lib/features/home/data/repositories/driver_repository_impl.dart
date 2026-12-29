import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/offline/cached_data.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/branch_ref.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/driver_repository.dart';
import '../datasources/driver_remote_data_source.dart';

class DriverRepositoryImpl implements DriverRepository {
  const DriverRepositoryImpl(this._remote, [this._network]);

  final DriverRemoteDataSource _remote;
  final NetworkInfo? _network;

  @override
  Future<Result<CachedData<List<DriverTrip>>>> trips({
    TripStatus? status,
  }) async {
    final result = await _guard(_remote.trips);
    return result.fold(
      (failure) => ResultFailure(failure),
      (all) => Success(
        status == null
            ? all
            : all.map(
                (trips) =>
                    trips.where((trip) => trip.status == status).toList(),
              ),
      ),
    );
  }

  @override
  Future<Result<CachedData<DriverTrip>>> trip(
    int id, {
    TripKind kind = TripKind.intercity,
  }) => _guard(() => _remote.trip(id, kind: kind));

  @override
  Future<Result<DepartResult>> depart(
    int id, {
    TripKind kind = TripKind.intercity,
  }) => _mutation(() => _remote.depart(id, kind: kind));

  @override
  Future<Result<DriverTrip>> arrive(int id, {required String code}) =>
      _mutation(() => _remote.arrive(id, code: code));

  @override
  Future<Result<DriverTrip>> confirmDriverCheck(
    int id, {
    TripKind kind = TripKind.intercity,
    required DriverCheckStage stage,
    required List<int> shipmentIds,
  }) => _mutation(
    () => _remote.confirmDriverCheck(
      id,
      kind: kind,
      stage: stage,
      shipmentIds: shipmentIds,
    ),
  );

  @override
  Future<Result<DriverTrip>> hold(
    int id, {
    TripKind kind = TripKind.intercity,
    String? reason,
  }) => _mutation(() => _remote.hold(id, kind: kind, reason: reason));

  @override
  Future<Result<DriverTrip>> resume(
    int id, {
    TripKind kind = TripKind.intercity,
  }) => _mutation(() => _remote.resume(id, kind: kind));

  @override
  Future<Result<CachedData<List<Vehicle>>>> vehicles() =>
      _guard(_remote.vehicles);

  @override
  Future<Result<Vehicle>> addVehicle({
    required String typeCode,
    required String model,
    int? year,
    required String plateNumber,
    required VehicleStatus status,
    required double maxLoadKg,
  }) => _mutation(
    () => _remote.addVehicle(
      typeCode: typeCode,
      model: model,
      year: year,
      plateNumber: plateNumber,
      status: status,
      maxLoadKg: maxLoadKg,
    ),
  );

  @override
  Future<Result<Vehicle>> updateVehicle(
    int id, {
    double? maxLoadKg,
    VehicleStatus? status,
  }) => _mutation(
    () => _remote.updateVehicle(id, maxLoadKg: maxLoadKg, status: status),
  );

  @override
  Future<Result<List<VehicleTypeOption>>> vehicleTypes() async {
    final result = await _guard(_remote.vehicleTypes);
    // The catalog must never block adding a vehicle: on failure
    // the bundled codes stand in.
    return result.fold(
      (_) => const Success(VehicleTypeOption.fallback),
      Success.new,
    );
  }

  @override
  Future<Result<CachedData<List<BranchRef>>>> branches() =>
      _guard(_remote.branches);

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  /// Mutations are online-only: offline they fail immediately
  /// with «غير متصل بالإنترنت» and are never queued or replayed.
  Future<Result<T>> _mutation<T>(Future<T> Function() call) async {
    final network = _network;
    if (network != null && !await network.isConnected) {
      return const ResultFailure(NetworkFailure('غير متصل بالإنترنت'));
    }
    try {
      return Success(await call());
    } catch (e) {
      if (e is NoInternetException || e is RequestTimeoutException) {
        return const ResultFailure(NetworkFailure('غير متصل بالإنترنت'));
      }
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}
