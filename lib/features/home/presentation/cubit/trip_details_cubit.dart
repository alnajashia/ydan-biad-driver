import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/trip_otp_store.dart';
import '../../domain/entities/branch_directory.dart';
import '../../domain/entities/driver_trip.dart';
import '../../domain/repositories/driver_repository.dart';

part 'trip_details_state.dart';

/// One trip's detail + its lifecycle actions (depart / arrive).
///
/// The trip OTP (Phase 8: one code per trip) is stored in secure
/// storage the moment depart returns it, so the details screen can
/// show the «waiting for branch handover» state and prefill the
/// arrive code — the driver shows the same code at the source
/// handover and again at the destination receipt.
class TripDetailsCubit extends Cubit<TripDetailsState> {
  TripDetailsCubit(this._repository, this.tripId, this._otpStore)
    : super(const TripDetailsLoading());

  final DriverRepository _repository;
  final int tripId;
  final TripOtpStore _otpStore;

  Future<void> load() async {
    emit(const TripDetailsLoading());
    final tripResult = await _repository.trip(tripId);
    final branchesResult = await _repository.branches();
    final storedOtp = await _otpStore.readOtp(tripId);
    tripResult.fold(
      (failure) => emit(TripDetailsError(failure.message)),
      (trip) => emit(
        TripDetailsLoaded(
          trip: trip,
          branches: branchesResult.fold(
            (_) => BranchDirectory.empty,
            BranchDirectory.fromList,
          ),
          storedOtpCode: storedOtp,
        ),
      ),
    );
  }

  Future<void> depart() async {
    final current = state;
    if (current is! TripDetailsLoaded || current.submitting) return;
    emit(current.copyWith(submitting: true, clearActionError: true));
    final result = await _repository.depart(tripId);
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
        await _otpStore.saveOtp(tripId, departed.otpCode);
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

  Future<void> arrive({required String code}) async {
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

  /// The backend's state-guard 422s are English sentences; translate
  /// the known ones, and surface anything else exactly as the
  /// server sent it — never swallow it.
  static String _actionErrorText(
    String message,
    Map<String, List<String>> fieldErrors,
  ) {
    final codeError = fieldErrors['code'];
    final statusError = fieldErrors['status'];
    final raw = (codeError != null && codeError.isNotEmpty)
        ? codeError.first
        : (statusError != null && statusError.isNotEmpty)
            ? statusError.first
            : message;
    return switch (raw) {
      'Only a scheduled trip can depart.' =>
        'لا يمكن بدء الرحلة: الرحلة ليست في حالة «مجدولة». حدّث الصفحة وحاول مجدداً.',
      'Only an in-progress trip can arrive.' =>
        'لا يمكن إنهاء الرحلة: الرحلة ليست «في الطريق» حالياً. حدّث الصفحة وحاول مجدداً.',
      'Verification code is invalid or expired.' =>
        'رمز الرحلة غير صحيح أو منتهٍ. تأكد من الرمز الذي حصلت عليه عند بدء الرحلة وحاول مجدداً.',
      'The code field is required.' =>
        'أدخل رمز الرحلة المكوّن من 6 أرقام لإنهاء الرحلة.',
      'The code field must be 6 characters.' =>
        'رمز الرحلة يجب أن يتكوّن من 6 أرقام.',
      _ => raw,
    };
  }
}
