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
    this.departedOtpCode,
    this.storedOtpCode,
    this.staleAt,
  });

  final DriverTrip trip;
  final BranchDirectory branches;

  /// A depart/arrive request is in flight.
  final bool submitting;

  /// The last action's failure message (e.g. the backend's 422),
  /// surfaced to the user as-is; cleared on the next attempt.
  final String? actionError;

  /// Set once depart/arrive succeeds: which transition completed,
  /// so the screen can navigate to the matching success page.
  final TripAction? completedAction;

  /// The OTP returned by the depart that just succeeded in this
  /// session (shown on the success screen).
  final String? departedOtpCode;

  /// The OTP read back from secure storage for this trip (set when
  /// the trip is already in progress — e.g. after an app restart).
  final String? storedOtpCode;

  /// Set when this detail (with its shipments) came from the
  /// offline cache: when it was last fetched live.
  final DateTime? staleAt;

  /// The ONE trip code the driver shows both keepers: the one
  /// just issued, the code the backend carries on the trip
  /// (assignment / transfer code), otherwise the stored OTP.
  String? get tripOtp => departedOtpCode ?? trip.code ?? storedOtpCode;

  TripDetailsLoaded copyWith({
    DriverTrip? trip,
    bool? submitting,
    String? actionError,
    bool clearActionError = false,
    TripAction? completedAction,
    String? departedOtpCode,
    String? storedOtpCode,
    bool clearStoredOtp = false,
    DateTime? staleAt,
    bool clearStale = false,
  }) => TripDetailsLoaded(
    trip: trip ?? this.trip,
    branches: branches,
    submitting: submitting ?? this.submitting,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
    completedAction: completedAction ?? this.completedAction,
    departedOtpCode: departedOtpCode ?? this.departedOtpCode,
    storedOtpCode: clearStoredOtp
        ? null
        : (storedOtpCode ?? this.storedOtpCode),
    staleAt: clearStale ? null : (staleAt ?? this.staleAt),
  );

  @override
  List<Object?> get props => [
    trip,
    branches.byId,
    submitting,
    actionError,
    completedAction,
    departedOtpCode,
    storedOtpCode,
    staleAt,
  ];
}

/// A lifecycle transition the driver can trigger from the details
/// screen.
enum TripAction { depart, arrive, driverCheck, hold, resume }
