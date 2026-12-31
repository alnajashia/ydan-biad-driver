import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/errors/error_model.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/home/data/datasources/driver_remote_data_source.dart';
import 'package:ydan_biad_driver/features/home/home.dart';

import 'fakes.dart';

/// Flexible branch-to-branch transport for the driver (Ahmed,
/// 2026-12-28): one shipment or a batch, same-city allowed,
/// pickup from the source warehouse keeper, transfer code given
/// to the destination warehouse keeper who confirms receipt —
/// custody stays «قيد الإنجاز» until he does.
Widget wrapApp(Widget home) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

/// ApiClient fake for the data-source boundary: intercity page +
/// transfer list, with an optional 404 on the transfer endpoint.
class FakeApiClient implements ApiClient {
  bool transferMissing = false;
  String? lastPostPath;

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    if (path == '/driver/trips') {
      return {
        'data': [tripJson(id: 1, number: 'TRP-000105', status: 'scheduled')],
        'meta': {
          'current_page': 1,
          'last_page': 1,
          'per_page': 100,
          'total': 1,
        },
      };
    }
    if (path == '/driver/transfer-trips') {
      if (transferMissing) {
        throw NotFoundException(
          const ErrorModel(statusCode: 404, message: 'not found'),
        );
      }
      return {
        'data': [
          transferTripJson(
            id: 1,
            number: 'TRF-000201',
            status: 'in_progress',
            transferCode: kTripOtp,
          ),
        ],
        'count': 1,
      };
    }
    throw UnimplementedError(path);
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
    lastPostPath = path;
    if (path == '/driver/transfer-trips/1/start') {
      return {
        'transfer_trip': transferTripJson(
          id: 1,
          number: 'TRF-000201',
          status: 'in_progress',
          transferCode: kTripOtp,
        ),
      };
    }
    throw UnimplementedError(path);
  }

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
  group('BranchTransferTripResource parsing', () {
    test('one shipment, same city, no vehicle, code while in progress', () {
      final trip = DriverTrip.fromJson(
        transferTripJson(
          id: 5,
          number: 'TRF-000201',
          status: 'in_progress',
          transferCode: kTripOtp,
        ),
      );
      expect(trip.kind, TripKind.branchTransfer);
      expect(trip.isTransfer, isTrue);
      expect(trip.shipmentsCount, 1);
      expect(trip.shipmentsText, 'شحنة واحدة');
      expect(trip.shipments, hasLength(1));
      expect(trip.vehiclePlate, isNull);
      expect(trip.transferCode, kTripOtp);
      expect(trip.status, TripStatus.inProgress);
      expect(trip.status.label, 'قيد الإنجاز');
      // Trip weight is the real shipment weight, never invented.
      expect(trip.totalWeight, 2.5);
      expect(trip.sourceBranchName, 'صنعاء');
      expect(trip.destinationBranchName, 'حدة');
    });

    test('unweighed shipment keeps the trip weight unknown', () {
      final json = transferTripJson(
        id: 5,
        number: 'TRF-000201',
        status: 'scheduled',
      );
      json['shipments'] = [
        {
          'id': 501,
          'tracking_number': 'YB-12601',
          'status': 'at_source_branch',
          'total_weight': null,
        },
      ];
      final trip = DriverTrip.fromJson(json);
      expect(trip.totalWeight, isNull);
      expect(trip.weightText, 'لم يوزن بعد');
      expect(trip.transferCode, isNull);
    });
  });

  group('DriverRemoteDataSource transfer trips', () {
    test('trips() merges intercity + transfer (ids may collide)', () async {
      final remote = DriverRemoteDataSource(FakeApiClient());
      final trips = (await remote.trips()).data;
      expect(trips, hasLength(2));
      expect(
        trips.map((t) => t.kind),
        containsAll([TripKind.intercity, TripKind.branchTransfer]),
      );
      final transfer = trips.firstWhere((t) => t.isTransfer);
      expect(transfer.shipmentsCount, 1);
      expect(transfer.transferCode, kTripOtp);
    });

    test('a backend without the transfer endpoint still lists trips', () async {
      final client = FakeApiClient()..transferMissing = true;
      final remote = DriverRemoteDataSource(client);
      final trips = (await remote.trips()).data;
      expect(trips, hasLength(1));
      expect(trips.single.kind, TripKind.intercity);
    });

    test('depart(transfer) is refused: the source keeper starts it', () async {
      final remote = DriverRemoteDataSource(FakeApiClient());
      await expectLater(
        remote.depart(1, kind: TripKind.branchTransfer),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('Transfer trip screens', () {
    late FakeDriverRepository driver;

    setUpAll(() async {
      final fakes = await registerTestDependencies();
      driver = fakes.driver;
    });

    setUp(() {
      driver.departFailure = null;
      driver.departedIds.clear();
      driver.driverChecks.clear();
      driver.driverCheckFailure = null;
      driver.tripsData = [];
      clearMockSecureStorage();
    });

    Future<void> pump(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(wrapApp(home));
      await tester.pumpAndSettle();
    }

    testWidgets('in-progress transfer: code for destination keeper, '
        'قيد الإنجاز, same-city, no self-arrive', (tester) async {
      driver.tripsData = [
        DriverTrip.fromJson(
          transferTripJson(
            id: 5,
            number: 'TRF-000201',
            status: 'in_progress',
            transferCode: kTripOtp,
          ),
        ),
      ];
      await pump(
        tester,
        const TripDetailsScreen(tripId: 5, kind: TripKind.branchTransfer),
      );

      expect(find.text('قيد الإنجاز'), findsWidgets);
      expect(find.text('شحنة واحدة'), findsWidgets);
      expect(find.text('بين فرعين داخل نفس المدينة'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('اعرض نفس الرمز على أمين مخزن فرع التسليم'),
        200,
      );
      expect(
        find.text('اعرض نفس الرمز على أمين مخزن فرع التسليم'),
        findsOneWidget,
      );
      expect(find.textContaining('أمين مخزن فرع التسليم'), findsWidgets);
      expect(find.textContaining(kTripOtp), findsOneWidget);
      expect(find.textContaining('رمز الرحلة'), findsOneWidget);
      // The driver cannot complete it himself.
      expect(find.text('إنهاء الرحلة / الوصول'), findsNothing);
      await tester.scrollUntilVisible(find.text('تحديث الحالة'), 200);
      expect(find.text('تحديث الحالة'), findsOneWidget);
    });

    testWidgets('scheduled one-shipment transfer: waiting for the source '
        'keeper handover, no driver start', (tester) async {
      driver.tripsData = [
        DriverTrip.fromJson(
          transferTripJson(id: 5, number: 'TRF-000201', status: 'scheduled'),
        ),
      ];
      await pump(
        tester,
        const TripDetailsScreen(tripId: 5, kind: TripKind.branchTransfer),
      );

      expect(find.text('شحنة واحدة'), findsWidgets);
      await tester.scrollUntilVisible(find.text('YB-12601'), 200);
      expect(find.text('YB-12601'), findsOneWidget);
      // The keeper's handover starts the trip — no بدء button;
      // the driver checks the shipments and presses «تم» first.
      expect(find.widgetWithText(ElevatedButton, 'بدء'), findsNothing);
      await tester.scrollUntilVisible(find.text('التحقق من الشحنات'), 200);
      expect(find.text('التحقق من الشحنات'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('تحديث الحالة'), 200);
      expect(find.text('تحديث الحالة'), findsOneWidget);
      expect(driver.departedIds, isEmpty);
    });

    testWidgets('trips list shows the same-city transfer trip', (tester) async {
      driver.tripsData = [
        DriverTrip.fromJson(
          transferTripJson(
            id: 5,
            number: 'TRF-000201',
            status: 'in_progress',
            transferCode: kTripOtp,
          ),
        ),
      ];
      DriverTrip? opened;
      await pump(
        tester,
        BlocProvider(
          create: (_) => TripsCubit(driver)..load(),
          child: TripsScreen(onOpenTripDetails: (trip) => opened = trip),
        ),
      );

      expect(find.text('رحلة TRF-000201'), findsOneWidget);
      expect(find.text('قيد الإنجاز'), findsWidgets);
      expect(find.text('نقل بين فرعين داخل نفس المدينة'), findsOneWidget);
      expect(find.text('شحنة واحدة'), findsWidgets);

      await tester.tap(find.text('رحلة TRF-000201'));
      await tester.pump();
      expect(opened?.kind, TripKind.branchTransfer);
      expect(opened?.id, 5);
    });
  });
}
