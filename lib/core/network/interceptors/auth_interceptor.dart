import 'package:dio/dio.dart';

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
    options.headers['Accept-Language'] = 'ar';
    final isPublic = options.extra['public'] == true;
    if (!isPublic) {
      final token = await _tokens.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}
