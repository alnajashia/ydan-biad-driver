// Trip code + driver shipment check («تم») — Ahmed, 2026-12-29:
// the ONE code for both keepers rides the trip payload, and the
// driver's check is sent to the server (`driver_checked`) at the
// source before the keeper can depart, and again at the
// destination before the keeper can receive.
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/errors/error_model.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/features/home/data/datasources/driver_remote_data_source.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/notifications/notifications.dart';

import 'fakes.dart';

class _FakeApiClient implements ApiClient {
  final List<({String path, Object? data})> posts = [];
  final Set<String> missingPaths = {};
  Map<String, dynamic>? checkResponse;
  Map<String, dynamic>? tripResponse;

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async {
    posts.add((path: path, data: data));
    if (missingPaths.contains(path)) {
      throw NotFoundException(
        const ErrorModel(statusCode: 404, message: 'Not found'),
      );
    }
    return checkResponse;
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async => tripResponse;

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) => throw UnimplementedError(path);
}

void main() {
  group('trip code parsing', () {
    test('trip_code / otp_code / code all carry the one code', () {
      for (final key in ['trip_code', 'otp_code', 'trip_otp', 'code']) {
        final json = tripJson(id: 1, number: 'TRP-1', status: 'scheduled');
        json[key] = kTripOtp;
        expect(DriverTrip.fromJson(json).code, kTripOtp, reason: key);
      }
    });

    test('transfer_code is the same code surface', () {
      final trip = DriverTrip.fromJson(
        transferTripJson(
          id: 5,
          number: 'TRF-1',
          status: 'in_progress',
          transferCode: kTripOtp,
        ),
      );
      expect(trip.code, kTripOtp);
    });

    test('a non-code value is never shown as the code', () {
      final json = tripJson(id: 1, number: 'TRP-1', status: 'scheduled');
      json['code'] = 'scheduled';
      expect(DriverTrip.fromJson(json).code, isNull);
    });
  });

  group('driver_checked parsing', () {
    test('stage-specific flags and timestamps', () {
      final json = tripJson(id: 1, number: 'TRP-1', status: 'in_progress');
      json['source_driver_checked_at'] = '2026-12-29T10:00:00Z';
      json['driver_checked_destination'] = true;
      final trip = DriverTrip.fromJson(json);
      expect(trip.driverCheckedSource, isTrue);
      expect(trip.driverCheckedDestination, isTrue);
    });

    test('generic driver_checked reads against the current stage', () {
      final scheduled = DriverTrip.fromJson(
        tripJson(
          id: 1,
          number: 'TRP-1',
          status: 'scheduled',
          driverChecked: true,
        ),
      );
      expect(scheduled.driverCheckedSource, isTrue);
      expect(scheduled.driverCheckedDestination, isFalse);

      final inProgress = DriverTrip.fromJson(
        tripJson(
          id: 1,
          number: 'TRP-1',
          status: 'in_progress',
          driverChecked: true,
        ),
      );
      expect(inProgress.driverCheckedDestination, isTrue);
    });

    test('nested driver_check object', () {
      final json = tripJson(id: 1, number: 'TRP-1', status: 'scheduled');
      json['driver_check'] = {
        'source': {'checked': true},
        'destination': {'checked': false},
      };
      final trip = DriverTrip.fromJson(json);
      expect(trip.driverCheckedSource, isTrue);
      expect(trip.driverCheckedDestination, isFalse);
    });
  });

  group('confirmDriverCheck endpoint', () {
    test('posts checked_shipment_ids to confirm-shipments', () async {
      final client = _FakeApiClient()
        ..checkResponse = {
          'trip': tripJson(
            id: 1,
            number: 'TRP-000105',
            status: 'scheduled',
            tripCode: kTripOtp,
            driverChecked: true,
          ),
        };
      final remote = DriverRemoteDataSource(client);
      final trip = await remote.confirmDriverCheck(
        1,
        stage: DriverCheckStage.source,
        shipmentIds: const [101, 102],
      );
      expect(client.posts.single.path, '/driver/trips/1/confirm-shipments');
      expect(client.posts.single.data, {
        'checked_shipment_ids': [101, 102],
      });
      expect(trip.driverCheckedSource, isTrue);
      expect(trip.code, kTripOtp);
    });

    test(
      'transfer trips use the transfer endpoint, destination stage',
      () async {
        final client = _FakeApiClient()
          ..checkResponse = {
            'transfer_trip': transferTripJson(
              id: 5,
              number: 'TRF-1',
              status: 'in_progress',
              transferCode: kTripOtp,
            ),
            'driver_checked': true,
          };
        final remote = DriverRemoteDataSource(client);
        final trip = await remote.confirmDriverCheck(
          5,
          kind: TripKind.branchTransfer,
          stage: DriverCheckStage.destination,
          shipmentIds: const [501],
        );
        expect(
          client.posts.single.path,
          '/driver/transfer-trips/5/confirm-shipments',
        );
        expect(trip.driverCheckedDestination, isTrue);
      },
    );

    test('a bare acknowledgement re-reads the trip', () async {
      final client = _FakeApiClient()
        ..checkResponse = {'message': 'ok', 'driver_checked': true}
        ..tripResponse = {
          'trip': tripJson(
            id: 1,
            number: 'TRP-1',
            status: 'scheduled',
            driverChecked: true,
          ),
        };
      final remote = DriverRemoteDataSource(client);
      final trip = await remote.confirmDriverCheck(
        1,
        stage: DriverCheckStage.source,
        shipmentIds: const [101],
      );
      expect(trip.driverCheckedSource, isTrue);
    });
  });

  group('notification trip code', () {
    test('structured trip_code + trip_number under data', () {
      final n = AppNotification.fromJson({
        'id': 1,
        'title': 'رحلة جديدة',
        'body': 'لديك رحلة جديدة',
        'is_read': false,
        'data': {'trip_code': kTripOtp, 'trip_number': 'TRP-000105'},
      });
      expect(n.tripOtp, kTripOtp);
      expect(n.displayTripNumber, 'TRP-000105');
    });

    test('body variants still read', () {
      const n = AppNotification(
        id: 1,
        title: 'رحلة جديدة',
        body: 'الكود: 482916 لفرع المصدر وفرع الوجهة',
        isRead: false,
      );
      expect(n.tripOtp, '482916');
    });
  });
}
