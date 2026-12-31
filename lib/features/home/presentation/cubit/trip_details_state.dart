part of 'trip_details_cubit.dart';

sealed class TripDetailsState extends Equatable {
  const TripDetailsState();

  @override
  List<Object?> get props => [];
}

class TripDetailsLoading extends TripDetailsState {
  const TripDetailsLoading();
}

class TripDetailsError extends TripDetailsState {
  const TripDetailsError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class TripDetailsLoaded extends TripDetailsState {
  const TripDetailsLoaded({
    required this.trip,
    required this.branches,
    this.submitting = false,
    this.actionError,
    this.completedAction,
    this.storedOtpCode,
    this.staleAt,
  });

  final DriverTrip trip;
  final BranchDirectory branches;

  /// A driver action («تم» / hold / resume) is in flight.
  final bool submitting;

  /// The last action's failure message (e.g. the backend's 422),
  /// surfaced to the user as-is; cleared on the next attempt.
  final String? actionError;

  /// Set once a driver action succeeds: which one completed.
  final TripAction? completedAction;

  /// The trip code read back from secure storage (stored by an
  /// older build; the code normally rides on the trip itself).
  final String? storedOtpCode;

  /// Set when this detail (with its shipments) came from the
  /// offline cache: when it was last fetched live.
  final DateTime? staleAt;

  /// The ONE trip code the driver shows both keepers: the code
  /// the backend carries on the trip (assignment / transfer
  /// code), otherwise the stored copy.
  String? get tripOtp => trip.code ?? storedOtpCode;

  TripDetailsLoaded copyWith({
    DriverTrip? trip,
    bool? submitting,
    String? actionError,
    bool clearActionError = false,
    TripAction? completedAction,
    String? storedOtpCode,
    DateTime? staleAt,
    bool clearStale = false,
  }) => TripDetailsLoaded(
    trip: trip ?? this.trip,
    branches: branches,
    submitting: submitting ?? this.submitting,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
    completedAction: completedAction ?? this.completedAction,
    storedOtpCode: storedOtpCode ?? this.storedOtpCode,
    staleAt: clearStale ? null : (staleAt ?? this.staleAt),
  );

  @override
  List<Object?> get props => [
    trip,
    branches.byId,
    submitting,
    actionError,
    completedAction,
    storedOtpCode,
    staleAt,
  ];
}

/// An action the driver himself can trigger. Starting and
/// completing a trip are NOT here: the warehouse keepers'
/// handovers do that (Ahmed, 2026-12-29).
enum TripAction { driverCheck, hold, resume }
