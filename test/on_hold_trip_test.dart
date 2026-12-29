import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/api_endpoints.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/home/data/datasources/driver_remote_data_source.dart';
import 'package:ydan_biad_driver/features/home/home.dart';

import 'fakes.dart';

/// Ahmed 2026-12-29: «معلقة» (on_hold) for the driver — «تعليق»
/// from «لم تُنجز» / «قيد الإنجاز» with an optional reason,
/// «استئناف» back to `previous_status`, chip + filter «معلقة».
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

Map<String, dynamic> heldTripJson() => {
  ...tripJson(id: 9, number: 'TRP-000109', status: 'on_hold'),
  'previous_status': 'in_progress',
  'held_at': '2026-12-29T10:30:00.000000Z',
  'hold_reason': 'عطل في المركبة',
};

class _RecordingClient implements ApiClient {
  final List<(String, Object?)> posts = [];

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
    posts.add((path, data));
    final held = path.endsWith('/hold');
    final trip = held
        ? heldTripJson()
        : tripJson(id: 9, number: 'TRP-000109', status: 'in_progress');
    return path.contains('transfer-trips')
        ? {'transfer_trip': trip}
        : {'trip': trip};
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) => throw UnimplementedError();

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

void main() {
  late FakeDriverRepository driver;

  setUpAll(() async {
    final fakes = await registerTestDependencies();
    driver = fakes.driver;
  });

  setUp(() {
    driver.holdFailure = null;
    driver.resumeFailure = null;
    driver.heldIds.clear();
    driver.heldKinds.clear();
    driver.heldReasons.clear();
    driver.resumedIds.clear();
    driver.tripsData = [];
    clearMockSecureStorage();
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrapApp(home));
    await tester.pumpAndSettle();
  }

  test('on_hold parses previous_status, held_at and hold_reason', () {
    final trip = DriverTrip.fromJson(heldTripJson());
    expect(trip.status, TripStatus.onHold);
    expect(trip.status.label, 'معلقة');
    expect(trip.isOnHold, isTrue);
    expect(trip.canResume, isTrue);
    expect(trip.canHold, isFalse);
    expect(trip.previousStatus, TripStatus.inProgress);
    expect(trip.heldAt, isNotNull);
    expect(trip.holdReason, 'عطل في المركبة');

    for (final status in ['scheduled', 'in_progress']) {
      final active = DriverTrip.fromJson(
        tripJson(id: 1, number: 'TRP-1', status: status),
      );
      expect(active.canHold, isTrue, reason: status);
      expect(active.canResume, isFalse, reason: status);
    }
    final done = DriverTrip.fromJson(
      tripJson(id: 2, number: 'TRP-2', status: 'completed'),
    );
    expect(done.canHold, isFalse);
    expect(done.canResume, isFalse);
  });

  test('hold/resume hit the contracted paths with hold_reason', () async {
    expect(ApiEndpoints.tripHold(9), '/trips/9/hold');
    expect(ApiEndpoints.tripResume(9), '/trips/9/resume');
    expect(
      ApiEndpoints.driverTransferTripHold(9),
      '/driver/transfer-trips/9/hold',
    );
    expect(
      ApiEndpoints.driverTransferTripResume(9),
      '/driver/transfer-trips/9/resume',
    );

    final client = _RecordingClient();
    final remote = DriverRemoteDataSource(client);
    final held = await remote.hold(9, reason: '  عطل في المركبة  ');
    expect(held.isOnHold, isTrue);
    expect(client.posts.last.$1, '/trips/9/hold');
    expect(client.posts.last.$2, {'hold_reason': 'عطل في المركبة'});

    await remote.hold(9, kind: TripKind.branchTransfer);
    expect(client.posts.last.$1, '/driver/transfer-trips/9/hold');
    expect(client.posts.last.$2, <String, dynamic>{});

    final resumed = await remote.resume(9);
    expect(resumed.status, TripStatus.inProgress);
    expect(resumed.holdReason, isNull);
    expect(client.posts.last.$1, '/trips/9/resume');

    await remote.resume(9, kind: TripKind.branchTransfer);
    expect(client.posts.last.$1, '/driver/transfer-trips/9/resume');
  });

  testWidgets('تعليق with reason, then استئناف back to لم تُنجز', (
    tester,
  ) async {
    driver.tripsData = [
      tripFromJson(tripJson(id: 1, number: 'TRP-000101', status: 'scheduled')),
    ];
    await pump(tester, const TripDetailsScreen(tripId: 1));
    expect(find.text('لم تُنجز'), findsWidgets);
    expect(find.text('تعليق'), findsOneWidget);
    expect(find.text('استئناف'), findsNothing);

    await tester.ensureVisible(find.text('تعليق'));
    await tester.tap(find.text('تعليق'));
    await tester.pumpAndSettle();
    expect(find.text('سبب التعليق (اختياري)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ازدحام شديد');
    await tester.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.text('تعليق'),
          )
          .last,
    );
    await tester.pumpAndSettle();

    expect(driver.heldIds, [1]);
    expect(driver.heldReasons, ['ازدحام شديد']);
    expect(find.text('معلقة'), findsWidgets);
    expect(find.text('ازدحام شديد'), findsOneWidget);
    expect(find.text('استئناف'), findsOneWidget);
    expect(find.text('تعليق'), findsNothing);
    expect(find.text('بدء'), findsNothing);

    await tester.ensureVisible(find.text('استئناف'));
    await tester.tap(find.text('استئناف'));
    await tester.pumpAndSettle();
    expect(driver.resumedIds, [1]);
    expect(find.text('لم تُنجز'), findsWidgets);
    expect(find.text('تعليق'), findsOneWidget);
    expect(find.text('استئناف'), findsNothing);
  });

  testWidgets('transfer trip قيد الإنجاز can be held too', (tester) async {
    driver.tripsData = [
      tripFromJson(
        transferTripJson(
          id: 5,
          number: 'TRF-000005',
          status: 'in_progress',
          transferCode: '482913',
        ),
      ),
    ];
    await pump(
      tester,
      const TripDetailsScreen(tripId: 5, kind: TripKind.branchTransfer),
    );
    expect(find.text('تعليق'), findsOneWidget);
    await tester.ensureVisible(find.text('تعليق'));
    await tester.tap(find.text('تعليق'));
    await tester.pumpAndSettle();
    // Reason is optional: confirm empty.
    await tester.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.text('تعليق'),
          )
          .last,
    );
    await tester.pumpAndSettle();
    expect(driver.heldIds, [5]);
    expect(driver.heldKinds, [TripKind.branchTransfer]);
    expect(find.text('معلقة'), findsWidgets);
    expect(find.text('استئناف'), findsOneWidget);
  });

  testWidgets('completed trip offers neither تعليق nor استئناف', (
    tester,
  ) async {
    driver.tripsData = [
      tripFromJson(tripJson(id: 3, number: 'TRP-000103', status: 'completed')),
    ];
    await pump(tester, const TripDetailsScreen(tripId: 3));
    expect(find.text('منجزة'), findsWidgets);
    expect(find.text('تعليق'), findsNothing);
    expect(find.text('استئناف'), findsNothing);
  });

  testWidgets('trips list has معلقة chip and filter with count', (
    tester,
  ) async {
    driver.tripsData = [
      tripFromJson(heldTripJson()),
      tripFromJson(tripJson(id: 1, number: 'TRP-000101', status: 'scheduled')),
    ];
    await pump(
      tester,
      BlocProvider(
        create: (_) => TripsCubit(driver)..load(),
        child: TripsScreen(onOpenTripDetails: (_) {}),
      ),
    );
    expect(find.text('معلقة (1)'), findsOneWidget);
    expect(find.text('معلقة'), findsWidgets);
    await tester.ensureVisible(find.text('معلقة (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معلقة (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('TRP-000109'), findsWidgets);
    expect(find.textContaining('TRP-000101'), findsNothing);
  });
}
