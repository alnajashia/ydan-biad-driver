import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/features/home/data/datasources/driver_remote_data_source.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/notifications/notifications.dart';

import 'fakes.dart';

/// Minimal [ApiClient] recording posts, for the data-source
/// boundary: depart must read the top-level `otp_code`, arrive
/// must send `{code}`.
class FakeApiClient implements ApiClient {
  Map<String, dynamic>? departResponse;
  Map<String, dynamic>? arriveResponse;
  String? lastPostPath;
  Object? lastPostData;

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
    lastPostPath = path;
    lastPostData = data;
    if (path.endsWith('/depart')) return departResponse;
    if (path.endsWith('/arrive')) return arriveResponse;
    throw UnimplementedError(path);
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) => throw UnimplementedError(path);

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
  group('DepartResult (POST /trips/{id}/depart)', () {
    test('parses the trip plus the top-level otp_code', () {
      final result = DepartResult.fromJson({
        'trip': tripJson(id: 1, number: 'TRP-000105', status: 'in_progress'),
        'otp_code': kTripOtp,
      });
      expect(result.trip.tripNumber, 'TRP-000105');
      expect(result.trip.status, TripStatus.inProgress);
      expect(result.otpCode, kTripOtp);
    });

    test('a depart response without otp_code is malformed', () {
      expect(
        () => DepartResult.fromJson({
          'trip': tripJson(id: 1, number: 'TRP-000105', status: 'scheduled'),
        }),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('DriverRemoteDataSource (depart / arrive)', () {
    late FakeApiClient client;
    late DriverRemoteDataSource remote;

    setUp(() {
      client = FakeApiClient();
      remote = DriverRemoteDataSource(client);
    });

    test('depart returns the OTP and hits /trips/{id}/depart', () async {
      client.departResponse = {
        'trip': tripJson(id: 1, number: 'TRP-000105', status: 'in_progress'),
        'otp_code': kTripOtp,
      };
      final result = await remote.depart(1);
      expect(result.otpCode, kTripOtp);
      expect(client.lastPostPath, '/trips/1/depart');
    });

    test('arrive posts the same trip OTP as {code}', () async {
      client.arriveResponse = {
        'trip': tripJson(id: 2, number: 'TRP-000106', status: 'completed'),
      };
      final trip = await remote.arrive(2, code: kTripOtp);
      expect(trip.status, TripStatus.completed);
      expect(client.lastPostPath, '/trips/2/arrive');
      expect(client.lastPostData, {'code': kTripOtp});
    });
  });

  group('TripOtpStore.normalize', () {
    test('keeps a 6-digit code, rejects anything else', () {
      expect(TripOtpStore.normalize('482916'), '482916');
      expect(TripOtpStore.normalize('48291'), isNull);
      expect(TripOtpStore.normalize('4829167'), isNull);
      expect(TripOtpStore.normalize('abcdef'), isNull);
      expect(TripOtpStore.normalize(null), isNull);
      expect(TripOtpStore.normalize('رمز 482916'), '482916');
    });
  });

  group('AppNotification.tripOtp', () {
    test('reads the code out of the depart notification body', () {
      const n = AppNotification(
        id: 1,
        title: 'بدأت الرحلة TRP-000105',
        body:
            'رمز الرحلة: 482916. أظهر هذا الرمز عند استلام الشحنات من فرع الإرسال وعند تسليمها في فرع التسليم.',
        isRead: false,
      );
      expect(n.tripOtp, '482916');
    });

    test('is null for notifications without a trip code', () {
      const n = AppNotification(
        id: 2,
        title: 'تنبيه صيانة',
        body: 'موعد صيانة المركبة اقترب',
        isRead: false,
      );
      expect(n.tripOtp, isNull);
    });
  });

  group('ShipmentStatus (Ahmed’s status list)', () {
    test('to_source_branch maps to في طريقها إلى فرع الإرسال', () {
      expect(
        ShipmentStatus.fromValue('to_source_branch'),
        ShipmentStatus.toSourceBranch,
      );
      expect(ShipmentStatus.toSourceBranch.label, 'في طريقها إلى فرع الإرسال');
    });

    test('exception statuses carry Ahmed’s labels', () {
      expect(ShipmentStatus.cancelled.label, 'ملغاة');
      expect(ShipmentStatus.onHold.label, 'معلقة');
    });
  });

  group('TripsLoaded.orderedTasks', () {
    test('active trips first, then the finished history', () {
      final loaded = TripsLoaded(
        trips: [
          tripFromJson(tripJson(id: 3, number: 'TRP-3', status: 'completed')),
          tripFromJson(tripJson(id: 1, number: 'TRP-1', status: 'scheduled')),
          tripFromJson(tripJson(id: 4, number: 'TRP-4', status: 'cancelled')),
          tripFromJson(tripJson(id: 2, number: 'TRP-2', status: 'in_progress')),
        ],
        branches: BranchDirectory.fromList(kBranches),
      );
      expect(loaded.orderedTasks.map((t) => t.tripNumber).toList(), [
        'TRP-2',
        'TRP-1',
        'TRP-3',
        'TRP-4',
      ]);
    });
  });
}
