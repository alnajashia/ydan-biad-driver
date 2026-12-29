import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/paginated_response.dart';
import '../../domain/entities/branch_ref.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/entities/vehicle.dart';

/// Talks to the driver endpoints through the core [ApiClient].
class DriverRemoteDataSource {
  const DriverRemoteDataSource(this._client);
  final ApiClient _client;

  /// The driver's trips from BOTH entities: intercity trips
  /// (GET /driver/trips, one wide page) merged with the flexible
  /// branch-to-branch transfer trips assigned to him
  /// (GET /driver/transfer-trips — 1..n shipments, same-city
  /// allowed), newest first. The tabs filter by status locally.
  ///
  /// A 404 from the transfer endpoint means the backend does not
  /// serve it yet — the intercity list still loads; any other
  /// failure is surfaced, never swallowed.
  Future<List<DriverTrip>> trips() async {
    // Every page: one wide page silently hid trips beyond 100
    // and understated the home/week counts.
    final intercity = <DriverTrip>[];
    var page = 1;
    while (true) {
      final response = await _client.get(
        ApiEndpoints.driverTrips,
        queryParameters: {'per_page': 100, 'page': page},
      );
      final parsed = PaginatedResponse.fromJson(
        _asMap(response),
        DriverTrip.fromJson,
      );
      intercity.addAll(parsed.items);
      if (!parsed.hasMore) break;
      page++;
    }
    final transfers = await _transferTrips();
    final all = [...transfers, ...intercity];
    all.sort((a, b) {
      final aDate = a.createdAt, bDate = b.createdAt;
      if (aDate == null || bDate == null) return 0;
      return bDate.compareTo(aDate);
    });
    return all;
  }

  /// GET /driver/transfer-trips → `{"data": [...], "count": n}`
  /// (active trips only; the transfer code rides along while a
  /// trip is «قيد الإنجاز»).
  Future<List<DriverTrip>> _transferTrips() async {
    final Object? response;
    try {
      response = await _client.get(ApiEndpoints.driverTransferTrips);
    } on NotFoundException {
      return const [];
    }
    final raw = _asMap(response)['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => DriverTrip.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// GET /driver/trips/{id} → `{"trip": {...}}`, or for a transfer
  /// trip GET /driver/transfer-trips/{id} → `{"transfer_trip": {...}}`.
  Future<DriverTrip> trip(int id, {TripKind kind = TripKind.intercity}) async {
    final response = await _client.get(
      kind == TripKind.branchTransfer
          ? ApiEndpoints.driverTransferTripById(id)
          : ApiEndpoints.driverTripById(id),
    );
    return DriverTrip.fromJson(_tripOf(response));
  }

  /// Starts a scheduled intercity trip: POST /trips/{id}/depart →
  /// `{"trip": {...}, "otp_code": "123456"}` — the ONE code shown
  /// to the warehouse keeper at pickup and again at receipt.
  /// Transfer trips have no driver start: the source keeper's
  /// handover starts them and issues the transfer code.
  Future<DepartResult> depart(
    int id, {
    TripKind kind = TripKind.intercity,
  }) async {
    if (kind == TripKind.branchTransfer) {
      throw ServerException(
        const ErrorModel(
          statusCode: 0,
          message:
              'هذه الرحلة تبدأ بتسليم أمين مخزن فرع المصدر للشحنات، '
              'حدّث الحالة بعد الاستلام منه.',
        ),
      );
    }
    final response = await _client.post(ApiEndpoints.tripDepart(id));
    return DepartResult.fromJson(_asMap(response));
  }

  /// POST /trips/{id}/arrive {code} → `{"trip": {...}}`.
  /// The code is the SAME trip OTP from depart; a wrong/missing
  /// code answers 422 (field `code`).
  Future<DriverTrip> arrive(int id, {required String code}) async {
    final response = await _client.post(
      ApiEndpoints.tripArrive(id),
      data: {'code': code},
    );
    return DriverTrip.fromJson(_tripOf(response));
  }

  /// «تم» — POST the driver's shipment check (Ahmed, 2026-12-29;
  /// backend contract merged the same day):
  /// `POST /driver/trips/{id}/confirm-shipments` (transfer:
  /// `/driver/transfer-trips/{id}/confirm-shipments`) with
  /// `{checked_shipment_ids: [all]}`. The source keeper cannot
  /// depart until the source check lands; the destination keeper
  /// cannot receive until the destination check lands — the
  /// server reads the stage from the trip's status.
  ///
  /// A response without a trip body re-reads the trip so the UI
  /// shows the server's own checked state.
  Future<DriverTrip> confirmDriverCheck(
    int id, {
    TripKind kind = TripKind.intercity,
    required DriverCheckStage stage,
    required List<int> shipmentIds,
  }) async {
    final isTransfer = kind == TripKind.branchTransfer;
    final response = await _client.post(
      isTransfer
          ? ApiEndpoints.driverTransferTripConfirmShipments(id)
          : ApiEndpoints.driverTripConfirmShipments(id),
      data: {'checked_shipment_ids': shipmentIds},
    );
    final tripJson = _tripJsonOf(response);
    if (tripJson != null) return DriverTrip.fromJson(tripJson);
    // Bare acknowledgement: re-read the trip for the server's
    // checked state.
    return trip(id, kind: kind);
  }

  /// GET /driver/vehicle → `{"vehicles": [...]}` (200, possibly
  /// empty — the backend returns a list, not a single vehicle).
  Future<List<Vehicle>> vehicles() async {
    final response = await _client.get(ApiEndpoints.driverVehicle);
    final map = _asMap(response);
    final raw = map['vehicles'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// GET /customer/reference/branches → `{"data": [...]}`.
  Future<List<BranchRef>> branches() async {
    final response = await _client.get(
      ApiEndpoints.referenceBranches,
      public: true,
    );
    final map = _asMap(response);
    final raw = map['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => BranchRef.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Map<String, dynamic> _tripOf(Object? response) {
    final tripJson = _tripJsonOf(response);
    if (tripJson != null) return tripJson;
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }

  /// The trip object inside a response, defensively: `{trip}`,
  /// `{transfer_trip}`, `{data: {...}}`, `{data: {trip}}`, or the
  /// trip itself at the top level (it carries `trip_number`).
  /// Sibling code/check fields beside the trip are merged in.
  Map<String, dynamic>? _tripJsonOf(Object? response) {
    if (response is! Map) return null;
    final map = Map<String, dynamic>.from(response);
    final data = map['data'];
    final root = data is Map ? Map<String, dynamic>.from(data) : map;
    final nested = root['trip'] ?? root['transfer_trip'];
    final Map<String, dynamic> tripJson;
    if (nested is Map) {
      tripJson = Map<String, dynamic>.from(nested);
    } else if (root.containsKey('trip_number') || root.containsKey('status')) {
      // A bare acknowledgement has neither; a flat trip has both.
      if (!root.containsKey('trip_number')) return null;
      tripJson = root;
    } else {
      return null;
    }
    for (final key in const [
      'trip_code',
      'otp_code',
      'transfer_code',
      'driver_checked',
      'driver_checked_at',
      'driver_checked_source',
      'driver_checked_destination',
      'source_driver_checked_at',
      'destination_driver_checked_at',
    ]) {
      if (!tripJson.containsKey(key) && root.containsKey(key)) {
        tripJson[key] = root[key];
      }
    }
    return tripJson;
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }
}
