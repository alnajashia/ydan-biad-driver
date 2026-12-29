import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

import '../errors/dio_error_mapper.dart';
import 'api_client.dart';

/// Dio-backed [ApiClient] with two double-submit guards:
///
/// 1. In-flight dedupe: an identical mutating request (same method,
///    path, query and body) that is already running is never sent
///    twice — the second caller awaits the first request's result.
///    This covers rapid double taps that land before the UI has
///    rebuilt the button as disabled. The entry clears as soon as
///    the request settles, so a deliberate retry always goes through.
///
/// 2. Idempotency-Key: creation POSTs protected by the backend
///    `idempotent` middleware carry one UUID per form submission,
///    reused ONLY when retrying that same submission (identical
///    payload after an error/timeout), so the backend replays the
///    first response instead of creating a duplicate. Editing the
///    payload mints a fresh key (key reuse with a different payload
///    is a backend 409), and success clears the key so a later
///    legitimate identical creation gets a fresh UUID. Callers may
///    pass an explicit `idempotencyKey` to override.
class DioApiClient implements ApiClient {
  DioApiClient(this._dio);
  final Dio _dio;

  final Map<String, Future<Object?>> _inFlight = {};
  final Map<String, String> _submissionKeys = {};

  /// Backend creation endpoints carrying the `idempotent` middleware
  /// (routes/api.php). This app currently calls none of them — its
  /// POSTs are actions (login, verify, depart/arrive, mark-read) —
  /// but the guard is in the API layer so any creation call added
  /// later is protected without further wiring.
  static const Set<String> _creationPostPaths = {
    '/register',
    '/users',
    '/jobs',
    '/admin/parcel-types',
    '/branches',
    '/cities',
    '/districts',
    '/prices',
    '/vehicles',
    '/admin/vehicle-types',
    '/employees',
    '/branch-manager/employees',
    '/branch-manager/employees/existing',
    '/admin/employees/with-account',
    '/holidays',
    '/working-days',
    '/trips',
    '/employee/shipments',
    '/customers',
    '/parcel-types/request',
    '/addresses',
    '/shipments',
  };

  static final RegExp _tripAssignPath = RegExp(r'^/trips/\d+/shipments$');

  bool _isCreationPost(String path) {
    final clean = path.split('?').first;
    return _creationPostPaths.contains(clean) ||
        _tripAssignPath.hasMatch(clean);
  }

  String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  String _identity(
    String method,
    String path,
    Object? data,
    Map<String, dynamic>? queryParameters,
  ) {
    String encode(Object? value) {
      try {
        return jsonEncode(value);
      } catch (_) {
        return '$value';
      }
    }

    return '$method $path?${encode(queryParameters)} ${encode(data)}';
  }

  /// Runs [request] under the in-flight dedupe guard for [identity].
  Future<Object?> _guarded(
    String identity,
    Future<Object?> Function() request,
  ) {
    final existing = _inFlight[identity];
    if (existing != null) return existing;
    final future = request();
    _inFlight[identity] = future;
    void clear() {
      if (identical(_inFlight[identity], future)) {
        _inFlight.remove(identity);
      }
    }

    future.then((_) => clear(), onError: (_) => clear());
    return future;
  }

  Options _options({
    required bool public,
    String? idempotencyKey,
    Map<String, String>? headers,
  }) => Options(
    extra: {'public': public},
    headers: {...?headers, 'Idempotency-Key': ?idempotencyKey},
    // A conditional GET (If-None-Match) may answer a bodyless
    // 304; that is a success for the cache, not an error.
    validateStatus: headers == null || !headers.containsKey('If-None-Match')
        ? null
        : (status) =>
              status != null &&
              ((status >= 200 && status < 300) || status == 304),
  );

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) => _send(
    () => _dio.get<Object?>(
      path,
      queryParameters: queryParameters,
      options: _options(public: public, headers: headers),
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
    String? idempotencyKey,
  }) {
    final identity = _identity('POST', path, data, queryParameters);
    String? submissionKey = idempotencyKey;
    var trackedSubmission = false;
    if (submissionKey == null && _isCreationPost(path)) {
      submissionKey = _submissionKeys.putIfAbsent(identity, _newUuid);
      trackedSubmission = true;
    }
    final future = _guarded(
      identity,
      () => _send(
        () => _dio.post<Object?>(
          path,
          data: _body(data, isFormData),
          queryParameters: queryParameters,
          options: _options(public: public, idempotencyKey: submissionKey),
          cancelToken: cancelToken,
        ),
      ),
    );
    if (trackedSubmission) {
      // Success ends the submission: the next identical form is a new
      // creation and must mint a fresh key. Errors keep the key so
      // the retry of this submission reuses it.
      future.then((_) {
        if (_submissionKeys[identity] == submissionKey) {
          _submissionKeys.remove(identity);
        }
      }, onError: (_) {});
    }
    return future;
  }

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => _guarded(
    _identity('PUT', path, data, queryParameters),
    () => _send(
      () => _dio.put<Object?>(
        path,
        data: _body(data, isFormData),
        queryParameters: queryParameters,
        options: _options(public: false),
        cancelToken: cancelToken,
      ),
    ),
  );

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => _guarded(
    _identity('PATCH', path, data, queryParameters),
    () => _send(
      () => _dio.patch<Object?>(
        path,
        data: _body(data, isFormData),
        queryParameters: queryParameters,
        options: _options(public: false),
        cancelToken: cancelToken,
      ),
    ),
  );

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => _guarded(
    _identity('DELETE', path, data, queryParameters),
    () => _send(
      () => _dio.delete<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _options(public: false),
        cancelToken: cancelToken,
      ),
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
  }) {
    final identity = _identity('UPLOAD', path, {
      'file': filePath,
      'field': fieldName,
      ...?fields,
    }, null);
    return _guarded(identity, () async {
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
    });
  }

  Object? _body(Object? data, bool isFormData) {
    if (!isFormData || data == null) return data;
    if (data is Map<String, dynamic>) return FormData.fromMap(data);
    return data;
  }

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      if (response.statusCode == 304) return const ApiNotModified();
      return response.data;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
