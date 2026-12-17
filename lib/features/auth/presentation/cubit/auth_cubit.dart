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

  AppUser? get currentUser => switch (state) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };

  /// Called once at app start.
  Future<void> appStarted() async {
    AppUser? user;
    try {
      final restored = await _restoreSession(const NoParams());
      user = restored.valueOrNull;
    } catch (_) {
      // Restoration must never trap the app before first paint:
      // any failure simply means "signed out".
      user = null;
    }
    if (user != null) {
      SessionGuard.reset();
      emit(AuthAuthenticated(user));
    } else if (SessionGuard.isLatched) {
      // Suspended while restoring: keep the «تم إيقاف حسابك»
      // notice instead of a plain signed-out state.
      emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> login({required String phone, required String password}) async {
    emit(const AuthUnauthenticated(submitting: true));
    final result = await _login(LoginParams(phone: phone, password: password));
    result.fold(
      (failure) => emit(
        AuthUnauthenticated(
          error: failure.message,
          fieldErrors: failure.fieldErrors,
        ),
      ),
      (user) {
        SessionGuard.reset();
        emit(AuthAuthenticated(user));
      },
    );
  }

  /// The account was suspended mid-session: clear the whole
  /// session (tokens + cached user) and land on the login screen
  /// showing «تم إيقاف حسابك» (English UI: its equivalent).
  Future<void> accountSuspended() async {
    await _logout(const NoParams());
    emit(AuthUnauthenticated(error: ErrorMessages.accountSuspendedNotice));
  }

  /// Clears a shown login error as soon as the user edits the
  /// form, so a stale refusal never sits above corrected input.
  void clearLoginError() {
    final current = state;
    if (current is AuthUnauthenticated &&
        !current.submitting &&
        (current.error != null || current.fieldErrors.isNotEmpty)) {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> logout() async {
    await _logout(const NoParams());
    emit(const AuthUnauthenticated());
  }
}
