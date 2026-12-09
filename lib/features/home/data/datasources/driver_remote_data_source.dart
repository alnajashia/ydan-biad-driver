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

  /// GET /driver/trips — a paginated `TripResource` collection.
  /// The app loads a single wide page (per_page=100) and filters
  /// by status locally for the trips tabs.
  Future<List<DriverTrip>> trips() async {
    final response = await _client.get(
      ApiEndpoints.driverTrips,
      queryParameters: {'per_page': 100},
    );
    return PaginatedResponse.fromJson(
      _asMap(response),
      DriverTrip.fromJson,
    ).items;
  }

  /// GET /driver/trips/{id} → `{"trip": {...}}`.
  Future<DriverTrip> trip(int id) async {
    final response = await _client.get(ApiEndpoints.driverTripById(id));
    return DriverTrip.fromJson(_tripOf(response));
  }

  /// POST /trips/{id}/depart → `{"trip": {...}, "otp_code": "123456"}`.
  /// The OTP is the trip's ONE code: the driver shows it at the
  /// source handover and again at the destination receipt.
  Future<DepartResult> depart(int id) async {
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
    final trip = map['trip'];
    if (trip is Map) return Map<String, dynamic>.from(trip);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'Malformed server response'),
    );
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'Malformed server response'),
    );
  }
}
