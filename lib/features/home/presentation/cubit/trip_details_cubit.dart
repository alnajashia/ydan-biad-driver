import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/trip_otp_store.dart';
import '../../domain/entities/branch_directory.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/repositories/driver_repository.dart';

part 'trip_details_state.dart';

/// One trip's detail + the driver's own actions («تم» shipment
/// check, hold / resume). The driver never starts or ends a
/// trip himself (Ahmed, 2026-12-29): the source warehouse
/// keeper's handover departs it and the destination keeper's
/// receipt completes it, both with the ONE trip code.
///
/// The code normally rides on the trip response; an intercity
/// code stored by an older build is still read back so the
/// driver can show it to both keepers. Transfer codes are
/// re-readable from the backend and never touch local storage.
class TripDetailsCubit extends Cubit<TripDetailsState> {
  TripDetailsCubit(
    this._repository,
    this.tripId,
    this._otpStore, {
    this.kind = TripKind.intercity,
  }) : super(const TripDetailsLoading());

  final DriverRepository _repository;
  final int tripId;
  final TripOtpStore _otpStore;
  final TripKind kind;

  bool get _isTransfer => kind == TripKind.branchTransfer;

  Future<void> load() async {
    emit(const TripDetailsLoading());
    final tripResult = await _repository.trip(tripId, kind: kind);
    final branchesResult = await _repository.branches();
    // The OTP store is keyed by trip id alone; transfer trips live
    // in another table (ids can collide) and carry their code in
    // the response, so they never touch it.
    final storedOtp = _isTransfer ? null : await _otpStore.readOtp(tripId);
    tripResult.fold(
      (failure) => emit(TripDetailsError(failure.message)),
      (cached) => emit(
        TripDetailsLoaded(
          trip: cached.data,
          staleAt: cached.isStale ? cached.fetchedAt : null,
          branches: branchesResult.fold(
            (_) => BranchDirectory.empty,
            (branches) => BranchDirectory.fromList(branches.data),
          ),
          storedOtpCode: storedOtp,
        ),
      ),
    );
  }

  /// «تم» — send the driver's shipment check for [stage] to the
  /// server (`driver_checked`). Only a server success marks the
  /// stage checked here; a failure surfaces and the keeper's
  /// gate stays shut. Single-press: a second tap while in flight
  /// does nothing.
  Future<void> confirmDriverCheck({
    required DriverCheckStage stage,
    required List<int> shipmentIds,
  }) async {
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    if (current.trip.driverCheckedAt(stage)) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await _repository.confirmDriverCheck(
      tripId,
      kind: kind,
      stage: stage,
      shipmentIds: shipmentIds,
    );
    final latest = state;
    if (latest is! TripDetailsLoaded) return;
    result.fold(
      (failure) => emit(
        latest.copyWith(
          submitting: false,
          actionError: _actionErrorText(failure.message, failure.fieldErrors),
        ),
      ),
      (trip) {
        // The server accepted the check. If its response did not
        // echo the flag under a name we parse, the success itself
        // is the truth for this stage.
        final checked = trip.driverCheckedAt(stage)
            ? trip
            : trip.copyWith(
                driverCheckedSource: stage == DriverCheckStage.source
                    ? true
                    : trip.driverCheckedSource,
                driverCheckedDestination: stage == DriverCheckStage.destination
                    ? true
                    : trip.driverCheckedDestination,
              );
        emit(
          latest.copyWith(
            trip: checked,
            submitting: false,
            completedAction: TripAction.driverCheck,
          ),
        );
      },
    );
  }

  /// «تعليق»: «لم تُنجز» / «قيد الإنجاز» → «معلقة», with an
  /// optional reason. Single-press: a second call while one is
  /// in flight (or from any other status) does nothing.
  Future<void> hold({String? reason}) async {
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    if (!current.trip.canHold) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await _repository.hold(tripId, kind: kind, reason: reason);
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
          completedAction: TripAction.hold,
        ),
      ),
    );
  }

  /// «استئناف»: «معلقة» → its previous status.
  Future<void> resume() async {
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    if (!current.trip.canResume) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await _repository.resume(tripId, kind: kind);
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
          completedAction: TripAction.resume,
        ),
      ),
    );
  }

  /// The backend's state-guard 422s are English sentences; translate
  /// the known ones, and surface anything else exactly as the
  /// server sent it — never swallow it.
  static String _actionErrorText(
    String message,
    Map<String, List<String>> fieldErrors,
  ) {
    final codeError = fieldErrors['code'];
    final statusError = fieldErrors['status'] ?? fieldErrors['hold_reason'];
    final raw = (codeError != null && codeError.isNotEmpty)
        ? codeError.first
        : (statusError != null && statusError.isNotEmpty)
        ? statusError.first
        : message;
    return switch (raw) {
      'The driver has not checked the shipments yet.' =>
        'لم يتم تأكيد فحص الشحنات بعد. حدّد كل الشحنات واضغط «تم».',
      'Driver check is required before departure.' =>
        'يلزم تأكيد فحص الشحنات أولاً. حدّد كل الشحنات واضغط «تم».',
      _ => raw,
    };
  }
}
