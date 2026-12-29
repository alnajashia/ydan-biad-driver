import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/dio_api_client.dart';
import '../network/interceptors/auth_interceptor.dart';
import '../network/interceptors/logging_interceptor.dart';
import '../network/interceptors/token_refresh_interceptor.dart';
import '../network/network_info.dart';
import '../reference/reference_data.dart';
import '../storage/cache_helper.dart';
import '../storage/token_storage.dart';

/// Service locator. Core registrations live here; each feature adds
/// its own `register<X>Dependencies(sl)` called from [init].
final GetIt sl = GetIt.instance;

abstract final class Injection {
  static Future<void> init() async {
    // Storage
    sl.registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage(),
    );
    sl.registerLazySingleton<TokenStorage>(() => TokenStorage(sl()));
    final cache = await CacheHelper.create();
    sl.registerSingleton<CacheHelper>(cache);

    // Network
    sl.registerLazySingleton<Connectivity>(() => Connectivity());
    sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()));
    sl.registerLazySingleton<Dio>(() {
      final dio = Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: AppConfig.connectTimeout,
          receiveTimeout: AppConfig.receiveTimeout,
          sendTimeout: AppConfig.sendTimeout,
          headers: {'Content-Type': 'application/json'},
          responseType: ResponseType.json,
        ),
      );
      dio.interceptors.add(AuthInterceptor(sl<TokenStorage>()));
      dio.interceptors.add(
        TokenRefreshInterceptor(
          sl<TokenStorage>(),
          Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl)),
        ),
      );
      if (kDebugMode && AppConfig.enableHttpLogging) {
        dio.interceptors.add(LoggingInterceptor());
      }
      return dio;
    });
    sl.registerLazySingleton<ApiClient>(() => DioApiClient(sl()));

    // Unified reference payload: cached labels from the first
    // frame; main revalidates it (ETag) in the background.
    final reference = ReferenceService(sl<ApiClient>(), cache);
    sl.registerSingleton<ReferenceService>(reference);
    reference.loadCached();
  }
}
