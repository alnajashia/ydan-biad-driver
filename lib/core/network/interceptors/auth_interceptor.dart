import 'package:dio/dio.dart';

import '../../errors/error_messages.dart';
import '../session_guard.dart';
import '../../storage/token_storage.dart';

/// Attaches `Authorization: Bearer <access token>` to every request
/// (except explicitly public ones marked with `extra: {'public': true}`)
/// and always sends the headers Laravel expects for a JSON API client.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokens);
  final TokenStorage _tokens;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['Accept'] = 'application/json';
    // The backend localizes its messages from this header, so it
    // must follow the UI language (Arabic unless English is on).
    options.headers['Accept-Language'] = ErrorMessageLocale.isEnglish
        ? 'en'
        : 'ar';
    final isPublic = options.extra['public'] == true;
    if (!isPublic) {
      final token = await _tokens.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // Mid-session suspension: an authenticated request refused
    // because the account is suspended / not active clears the
    // session at once and sends the user to the login screen
    // with «تم إيقاف حسابك» instead of leaving stuck screens.
    // Public calls (login, register) keep their own, more
    // specific error handling and never trigger this.
    final request = err.requestOptions;
    final isPublic = request.extra['public'] == true;
    final authorization = request.headers['Authorization']?.toString() ?? '';
    if (!isPublic &&
        authorization.isNotEmpty &&
        SessionGuard.isAccountSuspendedResponse(
          statusCode: err.response?.statusCode,
          data: err.response?.data,
        )) {
      await _tokens.clear();
      await SessionGuard.notifyAccountSuspended();
    }
    handler.next(err);
  }
}
