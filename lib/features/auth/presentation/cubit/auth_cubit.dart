import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/network/session_guard.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';

part 'auth_state.dart';

/// Owns the session for the whole app: restore at start, login,
/// logout. The root gate listens to it.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._restoreSession, this._login, this._logout)
    : super(const AuthUnknown());

  final RestoreSessionUseCase _restoreSession;
  final LoginUseCase _login;
  final LogoutUseCase _logout;

  // Double-submit guards for login/logout/restore.
  bool _restoring = false;
  bool _loggingOut = false;
  bool _refreshingUser = false;

  /// Ticks the HTTP 429 wait down one second at a time.
  Timer? _retryTimer;

  AppUser? get currentUser => switch (state) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  /// When the on-screen account copy was last fetched live, set
  /// only while it is the offline cached copy.
  DateTime? get userStaleAt => switch (state) {
    AuthAuthenticated(:final staleAt) => staleAt,
    _ => null,
  };

  /// Called once at app start.
  Future<void> appStarted() async {
    if (_restoring) return;
    _restoring = true;
    AppUser? user;
    DateTime? staleAt;
    try {
      final restored = await _restoreSession(const NoParams());
      final cached = restored.valueOrNull;
      user = cached?.data;
      staleAt = (cached?.isStale ?? false) ? cached!.fetchedAt : null;
    } catch (_) {
      // Restoration must never trap the app before first paint:
      // any failure simply means "signed out".
      user = null;
    }
    _restoring = false;
    if (user != null) {
      SessionGuard.reset();
      emit(AuthAuthenticated(user, staleAt: staleAt));
    } else if (SessionGuard.isLatched) {
      // Suspended while restoring: keep the «تم إيقاف حسابك»
      // notice instead of a plain signed-out state.
      emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  /// Re-reads the signed-in user from the server (GET /me via
  /// the restore path, which also re-caches him). Called when the
  /// settings/profile tab opens and on pull-to-refresh there, so
  /// «الموقع الحالي» and متاح/في رحلة reflect the latest
  /// warehouse-keeper OTP handover instead of the login-time copy.
  /// A failed/offline refresh keeps the current user untouched.
  Future<void> refreshCurrentUser() async {
    if (_refreshingUser || state is! AuthAuthenticated) return;
    _refreshingUser = true;
    try {
      final restored = await _restoreSession(const NoParams());
      final cached = restored.valueOrNull;
      final user = cached?.data;
      if (state is! AuthAuthenticated) return;
      if (user != null) {
        final staleAt = (cached?.isStale ?? false) ? cached!.fetchedAt : null;
        if (user != currentUser || staleAt != userStaleAt) {
          emit(AuthAuthenticated(user, staleAt: staleAt));
        }
      } else if (SessionGuard.isLatched) {
        emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
      }
      // user == null without a suspension latch: keep the current
      // session rather than kicking the driver out on a hiccup.
    } catch (_) {
      // Keep the current user; the next open/refresh retries.
    } finally {
      _refreshingUser = false;
    }
  }

  Future<void> login({required String phone, required String password}) async {
    final current = state;
    if (current is AuthUnauthenticated &&
        (current.submitting || current.retryBlocked)) {
      // Already in flight, or the backend's per-phone block is
      // still counting down — never send early.
      return;
    }
    emit(const AuthUnauthenticated(submitting: true));
    final result = await _login(LoginParams(phone: phone, password: password));
    result.fold(
      (failure) {
        final seconds = failure.retryAfterSeconds ?? 0;
        emit(
          AuthUnauthenticated(
            error: failure.message,
            fieldErrors: failure.fieldErrors,
            retrySecondsLeft: seconds,
          ),
        );
        if (seconds > 0) _startRetryCountdown();
      },
      (user) {
        _retryTimer?.cancel();
        SessionGuard.reset();
        emit(AuthAuthenticated(user));
      },
    );
  }

  /// Counts the backend's rate-limit wait down live, one emit
  /// per second, so the login button label «حاول بعد X ثانية»
  /// updates and the button re-enables exactly at zero (the
  /// stale rate-limit banner clears with it).
  void _startRetryCountdown() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = state;
      if (current is! AuthUnauthenticated || !current.retryBlocked) {
        timer.cancel();
        return;
      }
      final left = current.retrySecondsLeft - 1;
      if (left <= 0) {
        timer.cancel();
        emit(const AuthUnauthenticated());
      } else {
        emit(current.copyWith(retrySecondsLeft: left));
      }
    });
  }

  /// The account was suspended mid-session: clear the whole
  /// session (tokens + cached user) and land on the login screen
  /// showing «تم إيقاف حسابك» (English UI: its equivalent).
  Future<void> accountSuspended() async {
    _retryTimer?.cancel();
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await _logout(const NoParams());
    } finally {
      _loggingOut = false;
    }
    emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
  }

  /// Clears a shown login error as soon as the user edits the
  /// form, so a stale refusal never sits above corrected input.
  /// A running rate-limit countdown is NOT cleared by editing:
  /// the block is per phone and ends only at zero.
  void clearLoginError() {
    final current = state;
    if (current is AuthUnauthenticated &&
        !current.submitting &&
        (current.error != null || current.fieldErrors.isNotEmpty)) {
      emit(AuthUnauthenticated(retrySecondsLeft: current.retrySecondsLeft));
    }
  }

  @override
  Future<void> close() {
    _retryTimer?.cancel();
    return super.close();
  }

  Future<void> logout() async {
    _retryTimer?.cancel();
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await _logout(const NoParams());
      emit(const AuthUnauthenticated());
    } finally {
      _loggingOut = false;
    }
  }
}
