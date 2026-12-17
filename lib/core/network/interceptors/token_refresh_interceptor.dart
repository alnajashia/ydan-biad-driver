import 'package:dio/dio.dart';

import '../../constants/api_endpoints.dart';
import '../../errors/error_messages.dart';
import '../../storage/token_storage.dart';
import '../auth_session.dart';
import '../session_guard.dart';

/// On a 401, exchanges the stored refresh token for a new pair via
/// `POST /auth/refresh` (the backend ROTATES refresh tokens: the old
/// one dies, so the new pair is always persisted) and retries the
/// original request once. Concurrent 401s share one refresh flight.
/// If the refresh fails, the session is cleared and the 401 stands.
class TokenRefreshInterceptor extends Interceptor {
  TokenRefreshInterceptor(this._tokens, this._refreshDio);

  final TokenStorage _tokens;

  /// A bare Dio (base URL only, no interceptors) for the refresh call.
  final Dio _refreshDio;

  Future<AuthSession?>? _inFlight;

  static const _authPaths = {
    ApiEndpoints.login,
    ApiEndpoints.register,
    ApiEndpoints.refresh,
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final isAuthCall = _authPaths.contains(request.path);
    // A suspended / not-active account mid-session signs out
    // immediately — no refresh attempt can revive it. Public /
    // auth calls (login) keep their own error handling.
    if (!isAuthCall &&
        request.extra['public'] != true &&
        SessionGuard.isAccountSuspendedResponse(
          statusCode: err.response?.statusCode,
          data: err.response?.data,
        )) {
      await _tokens.clear();
      await SessionGuard.notifyAccountSuspended();
      handler.next(err);
      return;
    }
    final alreadyRetried = request.extra['retried'] == true;
    if (err.response?.statusCode != 401 || isAuthCall || alreadyRetried) {
      handler.next(err);
      return;
    }

    final session = await _refresh();
    if (session == null) {
      await _tokens.clear();
      handler.next(err);
      return;
    }

    try {
      request.extra['retried'] = true;
      request.headers['Authorization'] = 'Bearer ${session.accessToken}';
      final response = await _refreshDio.fetch<Object?>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
      if (SessionGuard.isAccountSuspendedResponse(
        statusCode: retryError.response?.statusCode,
        data: retryError.response?.data,
      )) {
        await _tokens.clear();
        await SessionGuard.notifyAccountSuspended();
      }
      handler.next(retryError);
    }
  }

  Future<AuthSession?> _refresh() {
    return _inFlight ??= _doRefresh().whenComplete(() => _inFlight = null);
  }

  Future<AuthSession?> _doRefresh() async {
    final refreshToken = await _tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final response = await _refreshDio.post<Object?>(
        ApiEndpoints.refresh,
        data: {'refresh_token': refreshToken},
        options: Options(
          headers: {
            'Accept': 'application/json',
            'Accept-Language': ErrorMessageLocale.isEnglish ? 'en' : 'ar',
          },
        ),
      );
      final data = response.data;
      if (data is! Map) return null;
      final session = AuthSession.fromJson(Map<String, dynamic>.from(data));
      if (!session.isComplete) return null;
      await _tokens.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      return session;
    } on DioException catch (e) {
      if (SessionGuard.isAccountSuspendedResponse(
        statusCode: e.response?.statusCode,
        data: e.response?.data,
      )) {
        await _tokens.clear();
        await SessionGuard.notifyAccountSuspended();
      }
      return null;
    }
  }
}
