import '../constants/api_keys.dart';

/// A parsed login / refresh response from the backend — the shape is
/// flat (no `data` wrapper):
/// `{user: {...}, access_token, refresh_token, token_type: "Bearer",
///   expires_in: 3600}`.
///
/// Registration is different on purpose: it returns `201 {user, message}`
/// with NO tokens, because new accounts start `suspended` pending
/// activation — never try to parse a session out of it.
class AuthSession {
  const AuthSession({
    required this.userJson,
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresInSeconds,
  });

  final Map<String, dynamic> userJson;
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresInSeconds;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final user = json[AuthKeys.user];
    return AuthSession(
      userJson: user is Map<String, dynamic>
          ? user
          : (user is Map
                ? Map<String, dynamic>.from(user)
                : <String, dynamic>{}),
      accessToken: json[AuthKeys.accessToken]?.toString() ?? '',
      refreshToken: json[AuthKeys.refreshToken]?.toString() ?? '',
      tokenType: json[AuthKeys.tokenType]?.toString() ?? 'Bearer',
      expiresInSeconds: (json[AuthKeys.expiresIn] as num?)?.toInt() ?? 3600,
    );
  }

  bool get isComplete => accessToken.isNotEmpty && refreshToken.isNotEmpty;
}
