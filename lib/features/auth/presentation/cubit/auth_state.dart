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
  const AuthAuthenticated(this.user);
  final AppUser user;

  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    this.submitting = false,
    this.error,
    this.fieldErrors = const {},
  });

  final bool submitting;
  final String? error;
  final Map<String, List<String>> fieldErrors;

  String? errorFor(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  List<Object?> get props => [submitting, error, fieldErrors];
}
