import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/trip_otp_store.dart';
import '../../domain/entities/branch_directory.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/repositories/driver_repository.dart';

part 'trip_details_state.dart';

/// One trip's detail + its lifecycle actions (depart / arrive).
///
/// Intercity: the trip OTP (one code per trip) is stored in secure
/// storage the moment depart returns it, so the details screen can
/// show it for the warehouse keeper at the source pickup and
/// prefill the arrive code at the destination receipt.
///
/// Transfer (branch-to-branch): the transfer code is re-readable
/// from the backend while the trip is «قيد الإنجاز», so nothing is
/// stored locally — and the driver has no arrive action: the
/// destination branch's warehouse keeper confirms receipt with
/// the code, and only then does the trip complete.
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

  Future<void> depart() async {
    // A transfer trip starts with the source warehouse keeper's
    // handover, never from the driver app.
    if (_isTransfer) return;
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await _repository.depart(tripId, kind: kind);
    final latest = state;
    if (latest is! TripDetailsLoaded) return;
    await result.fold(
      (failure) async => emit(
        latest.copyWith(
          submitting: false,
          actionError: _actionErrorText(failure.message, failure.fieldErrors),
        ),
      ),
      (departed) async {
        if (!_isTransfer) {
          await _otpStore.saveOtp(tripId, departed.otpCode);
        }
        emit(
          latest.copyWith(
            trip: departed.trip,
            submitting: false,
            completedAction: TripAction.depart,
            departedOtpCode: departed.otpCode,
          ),
        );
      },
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

  Future<void> arrive({required String code}) async {
    // A transfer trip is completed by the destination warehouse
    // keeper confirming the code — never by the driver himself.
    if (_isTransfer) return;
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await _repository.arrive(tripId, code: code);
    final latest = state;
    if (latest is! TripDetailsLoaded) return;
    await result.fold(
      (failure) async => emit(
        latest.copyWith(
          submitting: false,
          actionError: _actionErrorText(failure.message, failure.fieldErrors),
        ),
      ),
      (trip) async {
        // The code is spent: the trip is complete, drop the copy.
        await _otpStore.deleteOtp(tripId);
        emit(
          latest.copyWith(
            trip: trip,
            submitting: false,
            completedAction: TripAction.arrive,
            clearStoredOtp: true,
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
      'Only a scheduled trip can depart.' =>
        'لا يمكن بدء الرحلة: الرحلة ليست في حالة «لم تُنجز». حدّث الصفحة وحاول مجدداً.',
      'Only an in-progress trip can arrive.' =>
        'لا يمكن إنهاء الرحلة: الرحلة ليست «قيد الإنجاز» حالياً. حدّث الصفحة وحاول مجدداً.',
      'Verification code is invalid or expired.' =>
        'رمز الرحلة غير صحيح أو منتهٍ. تأكد من الرمز الذي حصلت عليه عند بدء الرحلة وحاول مجدداً.',
      'The code field is required.' =>
        'أدخل رمز الرحلة المكوّن من 6 أرقام لإنهاء الرحلة.',
      'The code field must be 6 characters.' =>
        'رمز الرحلة يجب أن يتكوّن من 6 أرقام.',
      'The driver has not checked the shipments yet.' =>
        'لم يتم تأكيد فحص الشحنات بعد. حدّد كل الشحنات واضغط «تم».',
      'Driver check is required before departure.' =>
        'يلزم تأكيد فحص الشحنات قبل بدء الرحلة. حدّد كل الشحنات واضغط «تم».',
      _ => raw,
    };
  }
}
