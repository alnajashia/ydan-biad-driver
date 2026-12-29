part of 'auth_cubit.dart';

/// Where the app stands authentication-wise. The root gate maps
/// these to: shell (authenticated) or the login screen.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Session restore has not finished yet.
class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user, {this.staleAt});
  final AppUser user;

  /// Set when this account copy came from the offline cache:
  /// when it was last fetched live (stale notice on «حسابي»).
  final DateTime? staleAt;

  @override
  List<Object?> get props => [user, staleAt];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    this.submitting = false,
    this.error,
    this.fieldErrors = const {},
    this.retrySecondsLeft = 0,
  });

  final bool submitting;
  final String? error;
  final Map<String, List<String>> fieldErrors;

  /// Seconds left of a backend rate-limit block (HTTP 429) for
  /// this phone, counted down live by [AuthCubit]. While above
  /// zero the login button stays disabled and grey, labelled
  /// «حاول بعد X ثانية»; at zero it re-enables.
  final int retrySecondsLeft;

  bool get retryBlocked => retrySecondsLeft > 0;

  String? errorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  AuthUnauthenticated copyWith({
    bool? submitting,
    String? error,
    Map<String, List<String>>? fieldErrors,
    int? retrySecondsLeft,
  }) {
    return AuthUnauthenticated(
      submitting: submitting ?? this.submitting,
      error: error ?? this.error,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      retrySecondsLeft: retrySecondsLeft ?? this.retrySecondsLeft,
    );
  }

  @override
  List<Object?> get props => [submitting, error, fieldErrors, retrySecondsLeft];
}
