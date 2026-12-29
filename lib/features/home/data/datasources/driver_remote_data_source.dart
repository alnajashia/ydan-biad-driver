import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/paginated_response.dart';
import '../../../../core/offline/cached_data.dart';
import '../../../../core/reference/reference_data.dart';
import '../../../../core/storage/cache_helper.dart';
import '../../domain/entities/branch_ref.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/entities/vehicle.dart';

/// Talks to the driver endpoints through the core [ApiClient].
///
/// Reads (trips/tasks, trip details with shipments, vehicles,
/// branches) cache their raw JSON locally; when the live call
/// fails for connectivity the cached copy is served as stale
/// ([CachedData.isStale]) instead of an error. Mutations are
/// never cached or replayed — offline they fail (the repository
/// answers «غير متصل بالإنترنت»).
class DriverRemoteDataSource {
  const DriverRemoteDataSource(this._client, [this._cache]);
  final ApiClient _client;
  final CacheHelper? _cache;

  bool _isOffline(Object e) =>
      e is NoInternetException || e is RequestTimeoutException;

  Future<void> _store(String key, Map<String, dynamic> value) async {
    final cache = _cache;
    if (cache == null) return;
    try {
      await cache.setJson(key, {
        ...value,
        'fetched_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // A failed cache write must never fail the live call.
    }
  }

  ({List<Map<String, dynamic>> items, DateTime? fetchedAt})? _storedList(
    String key,
  ) {
    final stored = _cache?.getJson(key);
    final raw = stored?['items'];
    if (raw is! List) return null;
    return (
      items: [
        for (final e in raw.whereType<Map>()) Map<String, dynamic>.from(e),
      ],
      fetchedAt: DateTime.tryParse(stored?['fetched_at']?.toString() ?? ''),
    );
  }

  /// The driver's trips from BOTH entities: intercity trips
  /// (GET /driver/trips, one wide page) merged with the flexible
  /// branch-to-branch transfer trips assigned to him
  /// (GET /driver/transfer-trips — 1..n shipments, same-city
  /// allowed), newest first. The tabs filter by status locally.
  ///
  /// A 404 from the transfer endpoint means the backend does not
  /// serve it yet — the intercity list still loads; any other
  /// failure is surfaced, never swallowed.
  Future<CachedData<List<DriverTrip>>> trips() async {
    try {
      // Every page: one wide page silently hid trips beyond 100
      // and understated the home/week counts.
      final rawTrips = <Map<String, dynamic>>[];
      var page = 1;
      while (true) {
        final response = await _client.get(
          ApiEndpoints.driverTrips,
          queryParameters: {'per_page': 100, 'page': page},
        );
        final map = _asMap(response);
        final parsed = PaginatedResponse.fromJson(map, DriverTrip.fromJson);
        final raw = map['data'];
        if (raw is List) {
          rawTrips.addAll([
            for (final e in raw.whereType<Map>()) Map<String, dynamic>.from(e),
          ]);
        }
        if (!parsed.hasMore) break;
        page++;
      }
      rawTrips.addAll(await _transferTripsRaw());
      await _store(StorageKeys.cachedTrips, {'items': rawTrips});
      return CachedData.fresh(_sortedTrips(rawTrips));
    } catch (e) {
      final cached = _isOffline(e)
          ? _storedList(StorageKeys.cachedTrips)
          : null;
      if (cached == null) rethrow;
      return CachedData.stale(
        _sortedTrips(cached.items),
        fetchedAt: cached.fetchedAt,
      );
    }
  }

  List<DriverTrip> _sortedTrips(List<Map<String, dynamic>> raw) {
    final all = raw.map(DriverTrip.fromJson).toList();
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
  Future<List<Map<String, dynamic>>> _transferTripsRaw() async {
    final Object? response;
    try {
      response = await _client.get(ApiEndpoints.driverTransferTrips);
    } on NotFoundException {
      return const [];
    }
    final raw = _asMap(response)['data'];
    if (raw is! List) return const [];
    return [for (final e in raw.whereType<Map>()) Map<String, dynamic>.from(e)];
  }

  /// GET /driver/trips/{id} → `{"trip": {...}}`, or for a transfer
  /// trip GET /driver/transfer-trips/{id} → `{"transfer_trip": {...}}`.
  /// Offline: the cached detail (with its shipments), else the
  /// matching row of the cached trips list.
  Future<CachedData<DriverTrip>> trip(
    int id, {
    TripKind kind = TripKind.intercity,
  }) async {
    try {
      final response = await _client.get(
        kind == TripKind.branchTransfer
            ? ApiEndpoints.driverTransferTripById(id)
            : ApiEndpoints.driverTripById(id),
      );
      final tripJson = _tripOf(response);
      await _store(StorageKeys.cachedTrip(kind.name, id), {'trip': tripJson});
      return CachedData.fresh(DriverTrip.fromJson(tripJson));
    } catch (e) {
      if (!_isOffline(e)) rethrow;
      final stored = _cache?.getJson(StorageKeys.cachedTrip(kind.name, id));
      final tripJson = stored?['trip'];
      if (tripJson is Map) {
        return CachedData.stale(
          DriverTrip.fromJson(Map<String, dynamic>.from(tripJson)),
          fetchedAt: DateTime.tryParse(stored?['fetched_at']?.toString() ?? ''),
        );
      }
      final list = _storedList(StorageKeys.cachedTrips);
      if (list != null) {
        for (final raw in list.items) {
          final trip = DriverTrip.fromJson(raw);
          if (trip.id == id && trip.kind == kind) {
            return CachedData.stale(trip, fetchedAt: list.fetchedAt);
          }
        }
      }
      rethrow;
    }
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
          message: 'بانتظار تسليم الشحنات من أمين مخزن فرع الإرسال',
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
    return (await trip(id, kind: kind)).data;
  }

  /// GET /driver/vehicles → `{"vehicles": [...]}` (200, possibly
  /// empty). A 404 means the deployed backend predates the
  /// plural route — the legacy singular alias answers the same
  /// list, so read that instead of failing the screen.
  /// POST /trips/{id}/hold (intercity) or
  /// POST /driver/transfer-trips/{id}/hold (transfer) with an
  /// optional `hold_reason` → `{"trip": {...}}` /
  /// `{"transfer_trip": {...}}` in status `on_hold` («معلقة»),
  /// carrying `previous_status`, `held_at`, `hold_reason`.
  Future<DriverTrip> hold(
    int id, {
    TripKind kind = TripKind.intercity,
    String? reason,
  }) async {
    final trimmed = reason?.trim();
    final response = await _client.post(
      kind == TripKind.branchTransfer
          ? ApiEndpoints.driverTransferTripHold(id)
          : ApiEndpoints.tripHold(id),
      data: {if (trimmed != null && trimmed.isNotEmpty) 'hold_reason': trimmed},
    );
    return DriverTrip.fromJson(_tripOf(response));
  }

  /// POST /trips/{id}/resume (intercity) or
  /// POST /driver/transfer-trips/{id}/resume (transfer) → the
  /// trip back in its `previous_status`, hold record cleared.
  Future<DriverTrip> resume(
    int id, {
    TripKind kind = TripKind.intercity,
  }) async {
    final response = await _client.post(
      kind == TripKind.branchTransfer
          ? ApiEndpoints.driverTransferTripResume(id)
          : ApiEndpoints.tripResume(id),
    );
    return DriverTrip.fromJson(_tripOf(response));
  }

  Future<CachedData<List<Vehicle>>> vehicles() async {
    try {
      Object? response;
      try {
        response = await _client.get(ApiEndpoints.driverVehicles);
      } on NotFoundException {
        response = await _client.get(ApiEndpoints.driverVehicle);
      }
      final raw = _asMap(response)['vehicles'];
      final items = raw is List
          ? [for (final e in raw.whereType<Map>()) Map<String, dynamic>.from(e)]
          : <Map<String, dynamic>>[];
      await _store(StorageKeys.cachedVehicles, {'items': items});
      return CachedData.fresh(items.map(Vehicle.fromJson).toList());
    } catch (e) {
      final cached = _isOffline(e)
          ? _storedList(StorageKeys.cachedVehicles)
          : null;
      if (cached == null) rethrow;
      return CachedData.stale(
        cached.items.map(Vehicle.fromJson).toList(),
        fetchedAt: cached.fetchedAt,
      );
    }
  }

  /// POST /driver/vehicles → 201 `{"vehicle": {...}}`.
  Future<Vehicle> addVehicle({
    required String typeCode,
    required String model,
    int? year,
    required String plateNumber,
    required VehicleStatus status,
    required double maxLoadKg,
  }) async {
    final response = await _client.post(
      ApiEndpoints.driverVehicles,
      data: {
        'type': typeCode,
        'model': model,
        'year': ?year,
        'plate_number': plateNumber,
        'status': status.value,
        'max_load_kg': maxLoadKg,
      },
    );
    return _vehicleOf(response);
  }

  /// PATCH /driver/vehicles/{id} with ONLY the two fields the
  /// driver may change: `max_load_kg` and `status`
  /// (active = تعمل / inactive = لا تعمل).
  Future<Vehicle> updateVehicle(
    int id, {
    double? maxLoadKg,
    VehicleStatus? status,
  }) async {
    final response = await _client.patch(
      ApiEndpoints.driverVehicleById(id),
      data: {'max_load_kg': ?maxLoadKg, 'status': ?status?.value},
    );
    return _vehicleOf(response);
  }

  Vehicle _vehicleOf(Object? response) {
    final map = _asMap(response);
    final raw = map['vehicle'] ?? map['data'];
    if (raw is Map) {
      return Vehicle.fromJson(Map<String, dynamic>.from(raw));
    }
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
    );
  }

  /// The `vehicle_types` catalog from the unified reference
  /// payload (GET /api/reference, ETag-cached locally; labels
  /// render offline from the cached copy). Parsed defensively
  /// (list of {code, name_ar} or a code→label map); an
  /// empty/unreadable catalog falls back to the bundled codes
  /// so the add form always works.
  Future<List<VehicleTypeOption>> vehicleTypes() async {
    final cache = _cache;
    if (cache != null) {
      final reference = await ReferenceService(_client, cache).refresh();
      final rows = reference?.vehicleTypes ?? const [];
      final options = [
        for (final row in rows)
          if ((row['code']?.toString().trim() ?? '').isNotEmpty)
            VehicleTypeOption(
              code: row['code'].toString().trim(),
              label: (row['name_ar']?.toString().trim().isNotEmpty ?? false)
                  ? row['name_ar'].toString().trim()
                  : (VehicleType.fromValue(
                          row['code'].toString().trim(),
                        )?.bundledLabel ??
                        row['code'].toString().trim()),
            ),
      ];
      if (options.isNotEmpty) return options;
    }
    final response = await _client.get(ApiEndpoints.reference, public: true);
    final raw = _asMap(response)['vehicle_types'];
    final options = <VehicleTypeOption>[];
    if (raw is List) {
      for (final entry in raw.whereType<Map>()) {
        final code = (entry['code'] ?? entry['value'] ?? '').toString().trim();
        final label =
            (entry['name_ar'] ?? entry['label_ar'] ?? entry['label'] ?? '')
                .toString()
                .trim();
        if (code.isNotEmpty) {
          options.add(
            VehicleTypeOption(
              code: code,
              label: label.isEmpty
                  ? (VehicleType.fromValue(code)?.bundledLabel ?? code)
                  : label,
            ),
          );
        }
      }
    } else if (raw is Map) {
      raw.forEach((code, label) {
        final text = label is Map
            ? (label['name_ar'] ?? label['label_ar'] ?? label['ar'] ?? '')
                  .toString()
                  .trim()
            : label.toString().trim();
        if (code.toString().trim().isNotEmpty && text.isNotEmpty) {
          options.add(
            VehicleTypeOption(code: code.toString().trim(), label: text),
          );
        }
      });
    }
    return options.isEmpty ? VehicleTypeOption.fallback : options;
  }

  /// GET /customer/reference/branches → `{"data": [...]}`.
  /// Cached like the other reads so route names survive offline.
  Future<CachedData<List<BranchRef>>> branches() async {
    try {
      final response = await _client.get(
        ApiEndpoints.referenceBranches,
        public: true,
      );
      final raw = _asMap(response)['data'];
      final items = raw is List
          ? [for (final e in raw.whereType<Map>()) Map<String, dynamic>.from(e)]
          : <Map<String, dynamic>>[];
      await _store(StorageKeys.cachedBranches, {'items': items});
      return CachedData.fresh(items.map(BranchRef.fromJson).toList());
    } catch (e) {
      final cached = _isOffline(e)
          ? _storedList(StorageKeys.cachedBranches)
          : null;
      if (cached == null) rethrow;
      return CachedData.stale(
        cached.items.map(BranchRef.fromJson).toList(),
        fetchedAt: cached.fetchedAt,
      );
    }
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
