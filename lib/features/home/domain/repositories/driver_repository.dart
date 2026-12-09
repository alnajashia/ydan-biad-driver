import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/result.dart';
import '../entities/branch_ref.dart';
import '../entities/driver_trip.dart';
import '../entities/vehicle.dart';

/// The driver data contract: my trips, my vehicle(s) and the
/// public branch reference data used to name trip routes.
abstract interface class DriverRepository {
  /// GET /driver/trips — only the signed-in driver's trips.
  /// When [status] is given it is sent as the `status` filter.
  Future<Result<List<DriverTrip>>> trips({TripStatus? status});

  /// GET /driver/trips/{id} — own trip detail with its shipments
  /// (another driver's trip answers 404 on the backend).
  Future<Result<DriverTrip>> trip(int id);

  /// POST /trips/{id}/depart — starts a scheduled trip; its
  /// shipments move to `in_transit` on the server. Returns the
  /// trip plus its ONE trip OTP (shown at both handovers).
  Future<Result<DepartResult>> depart(int id);

  /// POST /trips/{id}/arrive {code} — completes an in-progress
  /// trip; its shipments move to `arrived_at_destination_branch`.
  /// [code] is the same trip OTP returned by [depart].
  Future<Result<DriverTrip>> arrive(int id, {required String code});

  /// GET /driver/vehicle — my vehicles (empty list when none).
  Future<Result<List<Vehicle>>> vehicles();

  /// GET /customer/reference/branches — active branches, for
  /// resolving trip route names.
  Future<Result<List<BranchRef>>> branches();
}
