import 'api_response.dart';

/// One page of a Laravel `paginate()` response:
/// `{data: [...], current_page, last_page, per_page, total, ...}`.
class PaginatedResponse<T> {
  const PaginatedResponse({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final raw = ApiResponse.asList(json);
    // Laravel resource collections nest the counters under `meta`;
    // a plain `paginate()` body keeps them at the top level.
    final meta = json['meta'] is Map
        ? Map<String, dynamic>.from(json['meta'] as Map)
        : json;
    int pick(String key, int fallback) =>
        (meta[key] as num?)?.toInt() ?? fallback;
    return PaginatedResponse<T>(
      items: raw
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      currentPage: pick('current_page', 1),
      lastPage: pick('last_page', 1),
      perPage: pick('per_page', raw.length),
      total: pick('total', raw.length),
    );
  }
}
