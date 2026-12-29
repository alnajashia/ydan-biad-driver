/// A read result that may have come from the local cache instead
/// of the server (offline mode). [isStale] is true exactly when
/// the network call failed and the cached copy was served;
/// [fetchedAt] is when that copy was last fetched live, so the UI
/// can show «آخر تحديث …» beside the stale notice.
class CachedData<T> {
  const CachedData(this.data, {this.fetchedAt, this.isStale = false});

  /// A live result, fetched just now.
  factory CachedData.fresh(T data) =>
      CachedData(data, fetchedAt: DateTime.now());

  /// A cached result served because the live call failed.
  const CachedData.stale(T data, {required DateTime? fetchedAt})
    : this(data, fetchedAt: fetchedAt, isStale: true);

  final T data;
  final DateTime? fetchedAt;
  final bool isStale;

  CachedData<R> map<R>(R Function(T data) convert) =>
      CachedData(convert(data), fetchedAt: fetchedAt, isStale: isStale);
}
