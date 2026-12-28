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

  /// The code the driver currently holds for this trip, if any:
  /// the one just issued, the transfer code the backend exposes
  /// while the trip is «قيد الإنجاز», otherwise the stored OTP.
  String? get tripOtp => departedOtpCode ?? trip.transferCode ?? storedOtpCode;

  TripDetailsLoaded copyWith({
    DriverTrip? trip,
    bool? submitting,
    String? actionError,
    bool clearActionError = false,
    TripAction? completedAction,
    String? departedOtpCode,
    String? storedOtpCode,
    bool clearStoredOtp = false,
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
  ];
}

/// A lifecycle transition the driver can trigger from the details
/// screen.
enum TripAction { depart, arrive }
