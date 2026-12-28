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
    final map = _asMap(response);
    final trip = map['trip'] ?? map['transfer_trip'];
    if (trip is Map) return Map<String, dynamic>.from(trip);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }
}
