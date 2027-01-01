import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/features/home/data/datasources/driver_remote_data_source.dart';

/// Approved deletion model (2027-01-01): trips/vehicles/branches
/// are soft-deleted on the server, so a row carrying `deleted_at`
/// must never enter the driver's lists, counts, search or vehicle
/// picker. (The driver app has no vehicle-delete action; a vehicle
/// deleted elsewhere simply leaves these lists.)
class _FakeApiClient implements ApiClient {
  final Map<String, Object? Function()> handlers = {};

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async => handlers[path]!();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  test('soft-deleted vehicles/branches/trips never reach the lists', () async {
    final client = _FakeApiClient();
    client.handlers['/driver/vehicles'] = () => {
      'vehicles': [
        {
          'id': 11,
          'model': 'Toyota Hilux',
          'plate_number': '111111',
          'max_load_kg': 1200,
          'type': 'hilux',
          'status': 'active',
        },
        {
          'id': 12,
          'model': 'مركبة محذوفة',
          'plate_number': '222222',
          'max_load_kg': 1000,
          'type': 'hilux',
          'status': 'active',
          'deleted_at': '2027-01-01T00:00:00Z',
        },
      ],
    };
    client.handlers['/customer/reference/branches'] = () => {
      'data': [
        {'id': 5, 'name': 'فرع التحرير'},
        {'id': 6, 'name': 'فرع محذوف', 'deleted_at': '2027-01-01T00:00:00Z'},
      ],
    };
    client.handlers['/driver/trips'] = () => {
      'data': [
        {'id': 21, 'trip_number': 'TR-21', 'status': 'scheduled'},
        {
          'id': 22,
          'trip_number': 'TR-22',
          'status': 'scheduled',
          'deleted_at': '2027-01-01T00:00:00Z',
        },
      ],
      'meta': {'current_page': 1, 'last_page': 1, 'total': 2},
    };
    client.handlers['/driver/transfer-trips'] = () => {
      'data': [
        {
          'id': 23,
          'trip_number': 'TR-23',
          'status': 'scheduled',
          'deleted_at': '2027-01-01T00:00:00Z',
        },
      ],
    };

    final source = DriverRemoteDataSource(client);
    expect((await source.vehicles()).data.map((v) => v.id), [11]);
    expect((await source.branches()).data.map((b) => b.id), [5]);
    expect((await source.trips()).data.map((t) => t.id), [21]);
  });
}
