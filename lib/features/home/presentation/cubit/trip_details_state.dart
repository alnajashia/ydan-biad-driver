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

  TripDetailsLoaded copyWith({
    DriverTrip? trip,
    bool? submitting,
    String? actionError,
    bool clearActionError = false,
    TripAction? completedAction,
  }) => TripDetailsLoaded(
    trip: trip ?? this.trip,
    branches: branches,
    submitting: submitting ?? this.submitting,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
    completedAction: completedAction ?? this.completedAction,
  );

  @override
  List<Object?> get props => [
    trip,
    branches.byId,
    submitting,
    actionError,
    completedAction,
  ];
}

/// A lifecycle transition the driver can trigger from the details
/// screen.
enum TripAction { depart, arrive }
