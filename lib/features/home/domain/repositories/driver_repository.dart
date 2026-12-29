import '../../../../core/constants/app_enums.dart';
import '../../../../core/offline/cached_data.dart';
import '../../../../core/utils/result.dart';
import '../entities/branch_ref.dart';
import '../entities/driver_trip.dart';
import '../entities/vehicle.dart';

/// The driver data contract: my trips, my vehicle(s) and the
/// public branch reference data used to name trip routes.
/// Reads may serve the locally cached copy offline (marked
/// stale in [CachedData]); mutations are online-only and fail
/// offline with «غير متصل بالإنترنت» — never queued or replayed.
abstract interface class DriverRepository {
  /// Only the signed-in driver's trips: intercity trips merged
  /// with the branch-to-branch transfer trips assigned to him
  /// (1..n shipments, same-city allowed). When [status] is given
  /// the merged list is filtered by it.
  Future<Result<CachedData<List<DriverTrip>>>> trips({TripStatus? status});

  /// Own trip detail with its shipments (another driver's trip
  /// answers 404 on the backend). [kind] picks the entity — the
  /// two tables' ids can collide.
  Future<Result<CachedData<DriverTrip>>> trip(
    int id, {
    TripKind kind = TripKind.intercity,
  });

  /// Starts a scheduled trip; its shipments move to `in_transit`
  /// on the server. Returns the trip plus its ONE code: shown to
  /// the warehouse keeper at pickup and at receipt (intercity),
  /// or given to the destination keeper who confirms receipt
  /// (transfer).
  Future<Result<DepartResult>> depart(
    int id, {
    TripKind kind = TripKind.intercity,
  });

  /// POST /trips/{id}/arrive {code} — completes an in-progress
  /// trip; its shipments move to `at_destination_branch`.
  /// [code] is the same trip OTP returned by [depart].
  Future<Result<DriverTrip>> arrive(int id, {required String code});

  /// «تم» — the driver checked every shipment at [stage] and
  /// confirms it to the server (`driver_checked`), opening the
  /// gate for that end's warehouse keeper. Returns the trip as
  /// the server now reports it.
  Future<Result<DriverTrip>> confirmDriverCheck(
    int id, {
    TripKind kind = TripKind.intercity,
    required DriverCheckStage stage,
    required List<int> shipmentIds,
  });

  /// Puts my «لم تُنجز» / «قيد الإنجاز» trip «معلقة» (`on_hold`)
  /// with an optional [reason]; [kind] picks the entity.
  Future<Result<DriverTrip>> hold(
    int id, {
    TripKind kind = TripKind.intercity,
    String? reason,
  });

  /// Resumes my «معلقة» trip to its previous status.
  Future<Result<DriverTrip>> resume(
    int id, {
    TripKind kind = TripKind.intercity,
  });

  /// GET /driver/vehicles — my vehicles (empty list when none).
  /// Any number of them may be تعمل at the same time. Offline:
  /// the cached list, marked stale.
  Future<Result<CachedData<List<Vehicle>>>> vehicles();

  /// POST /driver/vehicles — add one of my own vehicles.
  /// [typeCode] is a vehicle-types catalog code; [year] optional.
  Future<Result<Vehicle>> addVehicle({
    required String typeCode,
    required String model,
    int? year,
    required String plateNumber,
    required VehicleStatus status,
    required double maxLoadKg,
  });

  /// PATCH /driver/vehicles/{id} — the ONLY driver-side edit:
  /// الحمولة القصوى and/or تعمل/لا تعمل. Plate, type, model and
  /// year are never sent (the server refuses changing them).
  Future<Result<Vehicle>> updateVehicle(
    int id, {
    double? maxLoadKg,
    VehicleStatus? status,
  });

  /// The vehicle-type catalog for the add form (GET /reference
  /// `vehicle_types`, bundled fallback when unavailable).
  Future<Result<List<VehicleTypeOption>>> vehicleTypes();

  /// GET /customer/reference/branches — active branches, for
  /// resolving trip route names.
  Future<Result<CachedData<List<BranchRef>>>> branches();
}
