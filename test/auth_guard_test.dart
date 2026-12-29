import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/core/storage/cache_helper.dart';
import 'package:ydan_biad_driver/core/storage/token_storage.dart';
import 'package:ydan_biad_driver/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:ydan_biad_driver/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad_driver/features/auth/data/repositories/auth_repository_impl.dart';

/// A fake transport that answers POST /login with a canned flat
/// session whose user carries the given role/status.
class _FakeApiClient implements ApiClient {
  _FakeApiClient(this.userJson);
  final Map<String, dynamic> userJson;

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async => {
    'user': userJson,
    'access_token': 'access',
    'refresh_token': 'refresh',
    'token_type': 'Bearer',
    'expires_in': 3600,
  };

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async => {'data': userJson};

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => null;
}

Map<String, dynamic> _user({required String role, required String status}) => {
  'id': 5,
  'full_name': 'سالم السائق',
  'phone': '777555444',
  'gender': 'male',
  'status': status,
  'role': role,
  'customer': null,
};

Future<AuthRepositoryImpl> _repoFor(Map<String, dynamic> userJson) async {
  SharedPreferences.setMockInitialValues({});
  final cache = await CacheHelper.create();
  return AuthRepositoryImpl(
    AuthRemoteDataSource(_FakeApiClient(userJson)),
    AuthLocalDataSource(TokenStorage(const FlutterSecureStorage()), cache),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a customer account is refused with the driver-only message', () async {
    final repo = await _repoFor(_user(role: 'customer', status: 'active'));
    final result = await repo.login(phone: '777555444', password: 'secret123');
    final failure = result.failureOrNull;
    expect(failure, isNotNull);
    expect(failure!.message, contains('للسائقين فقط'));
  });

  test('a courier account is refused with the driver-only message', () async {
    final repo = await _repoFor(_user(role: 'courier', status: 'active'));
    final result = await repo.login(phone: '777555444', password: 'secret123');
    expect(result.failureOrNull?.message, contains('للسائقين فقط'));
  });

  test('a suspended driver is refused with the suspended message', () async {
    final repo = await _repoFor(_user(role: 'driver', status: 'suspended'));
    final result = await repo.login(phone: '777555444', password: 'secret123');
    final failure = result.failureOrNull;
    expect(failure, isNotNull);
    expect(failure!.message, 'حسابك موقوف، تواصل مع مدير النظام');
  });
}
