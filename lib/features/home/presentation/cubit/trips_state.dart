part of 'trips_cubit.dart';

sealed class TripsState extends Equatable {
  const TripsState();

  @override
  List<Object?> get props => [];
}

class TripsLoading extends TripsState {
  const TripsLoading();
}

class TripsError extends TripsState {
  const TripsError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class TripsLoaded extends TripsState {
  const TripsLoaded({
    required this.trips,
    required this.branches,
    this.filter,
    this.query = '',
    this.staleAt,
  });

  /// All of the driver's trips, newest first (server order).
  final List<DriverTrip> trips;
  final BranchDirectory branches;

  /// Status filter chosen on «رحلاتي» — `null` shows everything.
  final TripStatus? filter;

  /// Search text on «رحلاتي» (trip number, branch, shipment
  /// tracking number); empty shows everything.
  final String query;

  /// Set when these trips came from the offline cache: when the
  /// copy was last fetched live (stale notice on home/tasks).
  final DateTime? staleAt;

  bool matchesQuery(DriverTrip trip) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [
      trip.tripNumber,
      trip.sourceBranchName ?? '',
      trip.destinationBranchName ?? '',
      branches.nameOf(trip.sourceBranchId, fallback: trip.sourceBranchName),
      branches.nameOf(
        trip.destinationBranchId,
        fallback: trip.destinationBranchName,
      ),
      for (final s in trip.shipments ?? const <TripShipment>[])
        s.trackingNumber,
    ].any((v) => v.toLowerCase().contains(q));
  }

  List<DriverTrip> get visibleTrips => trips
      .where((trip) => filter == null || trip.status == filter)
      .where(matchesQuery)
      .toList();

  /// Count for a filter chip, within the current search.
  int countFor(TripStatus? status) => trips
      .where((trip) => status == null || trip.status == status)
      .where(matchesQuery)
      .length;

  /// The trip to feature as «الرحلة القادمة»: an in-progress trip
  /// first, then the earliest scheduled one.
  DriverTrip? get nextTrip {
    for (final trip in trips) {
      if (trip.status == TripStatus.inProgress) return trip;
    }
    final scheduled = trips
        .where((trip) => trip.status == TripStatus.scheduled)
        .toList();
    if (scheduled.isEmpty) {
      // A held trip still needs its carrier: feature it so
      // «استئناف» is reachable from home.
      for (final trip in trips) {
        if (trip.status == TripStatus.onHold) return trip;
      }
      return null;
    }
    scheduled.sort((a, b) {
      final aDate = a.createdAt, bDate = b.createdAt;
      if (aDate == null || bDate == null) return 0;
      return aDate.compareTo(bDate);
    });
    return scheduled.first;
  }

  /// Trips created this week (Monday-start), for «ملخص الاسبوع».
  int get weekTripsCount =>
      trips.where((trip) => _isThisWeek(trip.createdAt)).length;

  /// This week's trips that already completed.
  int get weekCompletedCount => trips
      .where(
        (trip) =>
            trip.status == TripStatus.completed &&
            _isThisWeek(trip.arrivedAt ?? trip.createdAt),
      )
      .length;

  /// The home «مهامي» order: active trips first (in progress,
  /// then scheduled), then the finished history (completed, then
  /// cancelled) — server order kept inside each group.
  List<DriverTrip> get orderedTasks {
    int rank(DriverTrip trip) => switch (trip.status) {
      TripStatus.inProgress => 0,
      TripStatus.onHold => 1,
      TripStatus.scheduled => 2,
      TripStatus.completed => 3,
      TripStatus.cancelled => 4,
    };
    final ordered = List<DriverTrip>.of(trips);
    ordered.sort((a, b) => rank(a).compareTo(rank(b)));
    return ordered;
  }

  int get totalTrips => trips.length;

  TripsLoaded copyWith({
    TripStatus? filter,
    bool clearFilter = false,
    String? query,
  }) => TripsLoaded(
    trips: trips,
    branches: branches,
    filter: clearFilter ? null : (filter ?? this.filter),
    query: query ?? this.query,
    staleAt: staleAt,
  );

  static bool _isThisWeek(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - DateTime.monday));
    final nextMonday = monday.add(const Duration(days: 7));
    return !date.isBefore(monday) && date.isBefore(nextMonday);
  }

  @override
  List<Object?> get props => [trips, branches.byId, filter, query, staleAt];
}
