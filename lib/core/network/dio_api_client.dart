import 'package:dio/dio.dart';

import '../errors/dio_error_mapper.dart';
import 'api_client.dart';

class DioApiClient implements ApiClient {
  DioApiClient(this._dio);
  final Dio _dio;

  Options _options({required bool public}) =>
      Options(extra: {'public': public});

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: queryParameters,
      options: _options(public: public),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.post<Object?>(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameters,
      options: _options(public: public),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.put<Object?>(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameters,
      options: _options(public: false),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.patch<Object?>(
      path,
      data: _body(data, isFormData),
      queryParameters: queryParameters,
      options: _options(public: false),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.delete<Object?>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: _options(public: false),
      cancelToken: cancelToken,
    ),
  );

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final form = FormData.fromMap({
      ...?fields,
      fieldName: await MultipartFile.fromFile(filePath),
    });
    return _send(
      () => _dio.post<Object?>(
        path,
        data: form,
        options: _options(public: false),
        onSendProgress: onProgress,
        cancelToken: cancelToken,
      ),
    );
  }

  Object? _body(Object? data, bool isFormData) {
    if (!isFormData || data == null) return data;
    if (data is Map<String, dynamic>) return FormData.fromMap(data);
    return data;
  }

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
