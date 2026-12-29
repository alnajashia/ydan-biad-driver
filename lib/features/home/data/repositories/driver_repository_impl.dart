import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/branch_ref.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/driver_repository.dart';
import '../datasources/driver_remote_data_source.dart';

class DriverRepositoryImpl implements DriverRepository {
  const DriverRepositoryImpl(this._remote);

  final DriverRemoteDataSource _remote;

  @override
  Future<Result<List<DriverTrip>>> trips({TripStatus? status}) async {
    final result = await _guard(_remote.trips);
    return result.fold(
      (failure) => ResultFailure(failure),
      (all) => Success(
        status == null
            ? all
            : all.where((trip) => trip.status == status).toList(),
      ),
    );
  }

  @override
  Future<Result<DriverTrip>> trip(
    int id, {
    TripKind kind = TripKind.intercity,
  }) => _guard(() => _remote.trip(id, kind: kind));

  @override
  Future<Result<DepartResult>> depart(
    int id, {
    TripKind kind = TripKind.intercity,
  }) => _guard(() => _remote.depart(id, kind: kind));

  @override
  Future<Result<DriverTrip>> arrive(int id, {required String code}) =>
      _guard(() => _remote.arrive(id, code: code));

  @override
  Future<Result<DriverTrip>> confirmDriverCheck(
    int id, {
    TripKind kind = TripKind.intercity,
    required DriverCheckStage stage,
    required List<int> shipmentIds,
  }) => _guard(
    () => _remote.confirmDriverCheck(
      id,
      kind: kind,
      stage: stage,
      shipmentIds: shipmentIds,
    ),
  );

  @override
  Future<Result<List<Vehicle>>> vehicles() => _guard(_remote.vehicles);

  @override
  Future<Result<List<BranchRef>>> branches() => _guard(_remote.branches);

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}
