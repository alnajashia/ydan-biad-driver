import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/result.dart';
import '../../domain/entities/branch_directory.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/repositories/driver_repository.dart';

part 'trip_details_state.dart';

/// One trip's detail + its lifecycle actions (depart / arrive).
class TripDetailsCubit extends Cubit<TripDetailsState> {
  TripDetailsCubit(this._repository, this.tripId)
    : super(const TripDetailsLoading());

  final DriverRepository _repository;
  final int tripId;

  Future<void> load() async {
    emit(const TripDetailsLoading());
    final tripResult = await _repository.trip(tripId);
    final branchesResult = await _repository.branches();
    tripResult.fold(
      (failure) => emit(TripDetailsError(failure.message)),
      (trip) => emit(
        TripDetailsLoaded(
          trip: trip,
          branches: branchesResult.fold(
            (_) => BranchDirectory.empty,
            BranchDirectory.fromList,
          ),
        ),
      ),
    );
  }

  Future<void> depart() => _runAction(
    TripAction.depart,
    () => _repository.depart(tripId),
  );

  Future<void> arrive() => _runAction(
    TripAction.arrive,
    () => _repository.arrive(tripId),
  );

  Future<void> _runAction(
    TripAction action,
    Future<Result<DriverTrip>> Function() call,
  ) async {
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await call();
    final latest = state;
    if (latest is! TripDetailsLoaded) return;
    result.fold(
      (failure) => emit(
        latest.copyWith(
          submitting: false,
          actionError: _actionErrorText(failure.message, failure.fieldErrors),
        ),
      ),
      (trip) => emit(
        latest.copyWith(
          trip: trip,
          submitting: false,
          completedAction: action,
        ),
      ),
    );
  }

  /// The backend's state-guard 422s are English sentences; translate
  /// the two known ones, and surface anything else exactly as the
  /// server sent it — never swallow it.
  static String _actionErrorText(
    String message,
    Map<String, List<String>> fieldErrors,
  ) {
    final statusError = fieldErrors['status'];
    final raw = (statusError != null && statusError.isNotEmpty)
        ? statusError.first
        : message;
    return switch (raw) {
      'Only a scheduled trip can depart.' =>
        'لا يمكن بدء الرحلة: الرحلة ليست في حالة «مجدولة». حدّث الصفحة وحاول مجدداً.',
      'Only an in-progress trip can arrive.' =>
        'لا يمكن إنهاء الرحلة: الرحلة ليست «في الطريق» حالياً. حدّث الصفحة وحاول مجدداً.',
      _ => raw,
    };
  }
}
