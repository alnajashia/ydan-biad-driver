import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/core/network/network_info.dart';
import 'package:ydan_biad_driver/core/reference/reference_data.dart';
import 'package:ydan_biad_driver/core/storage/cache_helper.dart';
import 'package:ydan_biad_driver/core/widgets/stale_notice.dart';
import 'package:ydan_biad_driver/features/home/data/datasources/driver_remote_data_source.dart';
import 'package:ydan_biad_driver/features/home/data/repositories/driver_repository_impl.dart';
import 'package:ydan_biad_driver/features/home/domain/entities/driver_trip.dart';

import 'fakes.dart';

Map<String, dynamic> referencePayload(String version, String taskLabel) => {
  'version': version,
  'statuses': {
    'shipment': [
      {'code': 'on_hold', 'label_ar': 'معلقة', 'label_en': 'On Hold'},
      {
        'code': 'in_transit',
        'label_ar': 'في الطريق إلى فرع التسليم',
        'label_en': 'In Transit',
      },
    ],
    'task': [
      {'code': 'scheduled', 'label_ar': taskLabel, 'label_en': 'Not Done'},
      {'code': 'on_hold', 'label_ar': 'معلقة', 'label_en': 'On Hold'},
    ],
    'account': [
      {'code': 'active', 'label_ar': 'مفعّل', 'label_en': 'Active'},
    ],
    'request': [
      {
        'code': 'pending',
        'label_ar': 'بانتظار المراجعة',
        'label_en': 'Pending',
      },
    ],
  },
  'jobs': [
    {'id': 1, 'code': null, 'name_ar': 'سائق', 'name_en': ''},
  ],
  'permissions': [
    {'code': 'shipments.view', 'label_ar': 'عرض الشحنات', 'group': 'shipments'},
  ],
  'company': {'name_ar': 'يد بيد'},
  'terms': {'ar': '', 'en': ''},
  'faq': <Object?>[],
  'limits': {'password_min': 8},
  'vehicle_types': [
    {'id': 1, 'code': 'truck', 'name_ar': 'شاحنة كبيرة', 'name_en': 'Truck'},
  ],
  'templates': {'sms': <Object?>[]},
};

/// Scripted ApiClient: answers by path, records headers, and can
/// be switched offline mid-test.
class _Client implements ApiClient {
  bool offline = false;
  Object? referenceResponse;
  final List<Map<String, String>?> getHeaders = [];
  final List<String> posts = [];

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    getHeaders.add(headers);
    if (offline) throw const NoInternetException();
    return switch (path) {
      '/reference' => referenceResponse,
      '/driver/trips' => {
        'data': [
          tripJson(
            id: 1,
            number: 'TRP-1',
            status: 'scheduled',
            withShipments: true,
          ),
        ],
        'current_page': 1,
        'last_page': 1,
        'per_page': 100,
        'total': 1,
      },
      '/driver/transfer-trips' => {'data': <Object?>[]},
      '/driver/trips/1' => {
        'trip': tripJson(
          id: 1,
          number: 'TRP-1',
          status: 'scheduled',
          withShipments: true,
        ),
      },
      '/driver/vehicles' => {
        'vehicles': [
          {
            'id': 5,
            'type': 'truck',
            'model': 'دينا',
            'plate_number': '12345',
            'status': 'active',
            'max_load_kg': 3000,
          },
        ],
      },
      '/customer/reference/branches' => {
        'data': [
          {'id': 1, 'name': 'صنعاء', 'city_name': 'صنعاء'},
        ],
      },
      _ => throw UnimplementedError(path),
    };
  }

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
    posts.add(path);
    if (offline) throw const NoInternetException();
    return {'trip': tripJson(id: 1, number: 'TRP-1', status: 'on_hold')};
  }

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) => throw UnimplementedError();
}

class _Network implements NetworkInfo {
  bool connected = true;
  @override
  Future<bool> get isConnected async => connected;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CacheHelper cache;
  late _Client client;

  setUp(() async {
    ReferenceData.current = null;
    SharedPreferences.setMockInitialValues({});
    cache = await CacheHelper.create();
    client = _Client();
  });

  tearDown(() => ReferenceData.current = null);

  group('reference payload', () {
    test('fetch caches payload + ETag; labels come from cache', () async {
      client.referenceResponse = referencePayload('v1', 'لم تُنجز بعد');
      final service = ReferenceService(client, cache);
      final data = await service.refresh();
      expect(data?.version, 'v1');
      expect(data?.etag, '"ref-all-v1"');
      expect(TripStatus.scheduled.label, 'لم تُنجز بعد');
      expect(ShipmentStatus.onHold.label, 'معلقة');
      expect(VehicleType.truck.label, 'شاحنة كبيرة');
      expect(data?.jobs.single['name_ar'], 'سائق');
      expect(data?.limits['password_min'], 8);

      // A fresh service (app restart) loads the same copy offline.
      ReferenceData.current = null;
      client.offline = true;
      final restarted = ReferenceService(client, cache);
      expect(restarted.loadCached()?.version, 'v1');
      expect(TripStatus.scheduled.label, 'لم تُنجز بعد');
      expect((await restarted.refresh())?.version, 'v1');
    });

    test('refresh revalidates with If-None-Match; 304 keeps cache', () async {
      client.referenceResponse = referencePayload('v1', 'لم تُنجز');
      final service = ReferenceService(client, cache);
      await service.refresh();

      client.referenceResponse = const ApiNotModified();
      final kept = await service.refresh();
      expect(client.getHeaders.last, {'If-None-Match': '"ref-all-v1"'});
      expect(kept?.version, 'v1');
    });

    test('same version is a no-op; new version replaces labels', () async {
      client.referenceResponse = referencePayload('v1', 'لم تُنجز');
      final service = ReferenceService(client, cache);
      final first = await service.refresh();

      client.referenceResponse = referencePayload('v1', 'تسمية أخرى');
      expect(identical(await service.refresh(), first), isTrue);
      expect(TripStatus.scheduled.label, 'لم تُنجز');

      client.referenceResponse = referencePayload('v2', 'تسمية أخرى');
      expect((await service.refresh())?.version, 'v2');
      expect(TripStatus.scheduled.label, 'تسمية أخرى');
    });

    test('no cache: bundled labels, never raw codes', () {
      expect(TripStatus.scheduled.label, 'لم تُنجز');
      expect(TripStatus.onHold.label, 'معلقة');
      expect(ShipmentStatus.inTransit.label, 'في الطريق إلى فرع التسليم');
    });
  });

  group('offline reads', () {
    test('trips/details/vehicles/branches serve stale cache', () async {
      final remote = DriverRemoteDataSource(client, cache);
      expect((await remote.trips()).isStale, isFalse);
      expect((await remote.trip(1)).data.shipments, hasLength(3));
      expect((await remote.vehicles()).data.single.plateNumber, '12345');
      expect((await remote.branches()).data.single.name, 'صنعاء');

      client.offline = true;
      final trips = await remote.trips();
      expect(trips.isStale, isTrue);
      expect(trips.fetchedAt, isNotNull);
      expect(trips.data.single.tripNumber, 'TRP-1');

      final detail = await remote.trip(1);
      expect(detail.isStale, isTrue);
      expect(detail.data.shipments, hasLength(3));

      expect((await remote.vehicles()).isStale, isTrue);
      expect((await remote.branches()).isStale, isTrue);
    });

    test('offline with no cache still errors', () async {
      client.offline = true;
      final remote = DriverRemoteDataSource(client, cache);
      await expectLater(remote.trips(), throwsA(isA<NoInternetException>()));
    });
  });

  group('mutations are online-only', () {
    test('disconnected: «غير متصل بالإنترنت», nothing sent', () async {
      final network = _Network()..connected = false;
      final repo = DriverRepositoryImpl(
        DriverRemoteDataSource(client, cache),
        network,
      );
      final result = await repo.hold(1);
      expect(result.failureOrNull?.message, 'غير متصل بالإنترنت');
      expect(client.posts, isEmpty);
    });

    test('socket failure mid-mutation: same exact message', () async {
      client.offline = true;
      final repo = DriverRepositoryImpl(
        DriverRemoteDataSource(client, cache),
        _Network(),
      );
      final result = await repo.resume(1, kind: TripKind.intercity);
      expect(result.failureOrNull?.message, 'غير متصل بالإنترنت');
    });
  });

  testWidgets('stale notice names the last live update', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaleNotice(fetchedAt: DateTime(2026, 12, 29, 9, 5)),
        ),
      ),
    );
    expect(
      find.text('غير متصل بالإنترنت — آخر تحديث 29/12/2026 09:05'),
      findsOneWidget,
    );
  });
}
