import 'package:flutter/foundation.dart';

import '../constants/api_endpoints.dart';
import '../constants/storage_keys.dart';
import '../network/api_client.dart';
import '../storage/cache_helper.dart';

/// The unified backend reference payload (GET /api/reference,
/// backend PR #123): one source for status labels, jobs,
/// permissions, company, terms, FAQ, limits, vehicle types and
/// templates. `version` is a payload hash; the ETag is
/// `"ref-all-<version>"` and an unchanged payload answers 304 to
/// If-None-Match.
///
/// The payload is cached locally (with its ETag and fetch time)
/// and loaded from cache before any network call, so labels and
/// the vehicle-type catalog render offline. Enum `label` getters
/// consult [ReferenceData.current] and fall back to their bundled
/// Arabic label when no payload is cached yet — never to a raw
/// code.
class ReferenceData {
  const ReferenceData({
    required this.version,
    required this.payload,
    this.etag,
    this.fetchedAt,
  });

  /// Payload hash from the backend (`version` field).
  final String version;

  /// The whole payload as received, kept verbatim for caching.
  final Map<String, dynamic> payload;

  /// ETag to send back as If-None-Match on the next refresh.
  final String? etag;

  /// When this copy was fetched (null for a hand-built payload).
  final DateTime? fetchedAt;

  /// The copy labels are read from right now: the cached payload
  /// at startup, replaced by each successful refresh.
  static ReferenceData? current;

  /// Bumped whenever a fetched/cached payload replaces the
  /// labels, so the root widget rebuilds and a backend-renamed
  /// status label shows without restarting the app.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static void replaced(ReferenceData data) {
    current = data;
    revision.value++;
  }

  factory ReferenceData.fromPayload(
    Map<String, dynamic> payload, {
    String? etag,
    DateTime? fetchedAt,
  }) {
    final version = payload['version']?.toString() ?? '';
    return ReferenceData(
      version: version,
      payload: payload,
      etag: etag ?? (version.isEmpty ? null : '"ref-all-$version"'),
      fetchedAt: fetchedAt,
    );
  }

  Map<String, dynamic> get _statuses {
    final raw = payload['statuses'];
    return raw is Map ? Map<String, dynamic>.from(raw) : const {};
  }

  /// code → Arabic label for one status group
  /// (`shipment` / `task` / `account` / `request`).
  Map<String, String> statusLabels(String group) {
    final raw = _statuses[group];
    if (raw is! List) return const {};
    final labels = <String, String>{};
    for (final entry in raw.whereType<Map>()) {
      final code = entry['code']?.toString().trim() ?? '';
      final label = entry['label_ar']?.toString().trim() ?? '';
      if (code.isNotEmpty && label.isNotEmpty) labels[code] = label;
    }
    return labels;
  }

  String? shipmentLabel(String code) => statusLabels('shipment')[code];
  String? taskLabel(String code) => statusLabels('task')[code];
  String? accountLabel(String code) => statusLabels('account')[code];
  String? requestLabel(String code) => statusLabels('request')[code];

  /// Job rows (`{id, code, name, name_ar, name_en}`), verbatim.
  List<Map<String, dynamic>> get jobs => _rows(payload['jobs']);

  /// Permission rows (`{code, label_ar, label_en, group}`).
  List<Map<String, dynamic>> get permissions => _rows(payload['permissions']);

  /// Vehicle-type rows (`{id, code, name_ar, name_en}`).
  List<Map<String, dynamic>> get vehicleTypes =>
      _rows(payload['vehicle_types']);

  /// Arabic vehicle-type name for [code], when the catalog has it.
  String? vehicleTypeLabel(String code) {
    for (final row in vehicleTypes) {
      if (row['code']?.toString() == code) {
        final label = row['name_ar']?.toString().trim() ?? '';
        if (label.isNotEmpty) return label;
      }
    }
    return null;
  }

  Map<String, dynamic> get company => _map(payload['company']);
  Map<String, dynamic> get terms => _map(payload['terms']);
  List<Map<String, dynamic>> get faq => _rows(payload['faq']);
  Map<String, dynamic> get limits => _map(payload['limits']);
  Map<String, dynamic> get templates => _map(payload['templates']);

  static List<Map<String, dynamic>> _rows(Object? raw) => raw is List
      ? [
          for (final entry in raw.whereType<Map>())
            Map<String, dynamic>.from(entry),
        ]
      : const [];

  static Map<String, dynamic> _map(Object? raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : const {};
}

/// Loads, refreshes and caches the [ReferenceData] payload.
///
/// Startup: [loadCached] (synchronous, no network) so the first
/// frame already renders cached labels. Then [refresh] revalidates
/// with If-None-Match: a 304 keeps the cached copy, a 200 whose
/// `version` differs replaces it (same version: nothing to do),
/// and any network failure keeps the cache — refresh never throws
/// and never clears a good copy.
class ReferenceService {
  ReferenceService(this._client, this._cache);

  final ApiClient _client;
  final CacheHelper _cache;

  /// The cached copy, or null when none was ever fetched.
  ReferenceData? loadCached() {
    final stored = _cache.getJson(StorageKeys.cachedReference);
    final payload = stored?['payload'];
    if (payload is! Map) return null;
    final data = ReferenceData.fromPayload(
      Map<String, dynamic>.from(payload),
      etag: stored?['etag']?.toString(),
      fetchedAt: DateTime.tryParse(stored?['fetched_at']?.toString() ?? ''),
    );
    ReferenceData.replaced(data);
    return data;
  }

  /// Revalidate against GET /api/reference. Returns the copy now
  /// in force (fresh, unchanged, or the cached fallback offline).
  Future<ReferenceData?> refresh() async {
    final cached = ReferenceData.current ?? loadCached();
    try {
      final response = await _client.get(
        ApiEndpoints.reference,
        public: true,
        headers: cached?.etag == null ? null : {'If-None-Match': cached!.etag!},
      );
      if (response is ApiNotModified) return cached;
      if (response is! Map) return cached;
      final fresh = ReferenceData.fromPayload(
        Map<String, dynamic>.from(response),
        fetchedAt: DateTime.now(),
      );
      if (fresh.version.isEmpty) return cached;
      // Version-check: an identical version is the same payload,
      // even if the server ignored If-None-Match and sent a body.
      if (cached != null && cached.version == fresh.version) {
        return cached;
      }
      ReferenceData.replaced(fresh);
      try {
        await _cache.setJson(StorageKeys.cachedReference, {
          'payload': fresh.payload,
          'etag': fresh.etag,
          'fetched_at': fresh.fetchedAt?.toIso8601String(),
        });
      } catch (_) {
        // A failed cache write must not lose the fresh labels.
      }
      return fresh;
    } catch (_) {
      // Offline / server error: the cached copy stays in force.
      return cached;
    }
  }
}
