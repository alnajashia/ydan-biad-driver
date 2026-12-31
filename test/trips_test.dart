import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/notifications/notifications.dart';

import 'fakes.dart';

/// Wraps a screen the way the app does (Arabic, brand theme).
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

void main() {
  late FakeDriverRepository driver;
  late FakeNotificationsRepository notifications;

  setUpAll(() async {
    final fakes = await registerTestDependencies();
    driver = fakes.driver;
    notifications = fakes.notifications;
  });

  setUp(() {
    driver.tripsFailure = null;
    driver.vehiclesFailure = null;
    driver.departFailure = null;
    driver.arriveFailure = null;
    driver.departedIds.clear();
    driver.arrivedIds.clear();
    driver.arrivedCodes.clear();
    driver.departOtpCodes.clear();
    driver.driverChecks.clear();
    driver.driverCheckFailure = null;
    driver.tripsData = [];
    driver.vehiclesData = [];
    notifications.failure = null;
    notifications.items = [];
    notifications.markedRead.clear();
    notifications.markAllReadCalls = 0;
    clearMockSecureStorage();
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrapApp(home));
    await tester.pumpAndSettle();
  }

  group('Trips list', () {
    testWidgets('renders scheduled + completed trips from the API', (
      tester,
    ) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 1, number: 'TRP-000105', status: 'scheduled'),
        ),
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000104', status: 'completed'),
        ),
      ];
      await pump(
        tester,
        BlocProvider(
          create: (_) => TripsCubit(driver)..load(),
          child: TripsScreen(onOpenTripDetails: (_) {}),
        ),
      );

      expect(find.text('الرحلة النشطة / القادمة'), findsOneWidget);
      expect(find.text('رحلة TRP-000105'), findsOneWidget);
      expect(find.text('لم تُنجز'), findsWidgets);
      expect(find.text('رحلات سابقة (منجزة)'), findsOneWidget);
      expect(find.text('رحلة TRP-000104 • اليوم'), findsOneWidget);
      expect(find.text('منجزة'), findsWidgets);
    });

    testWidgets('empty state when the driver has no trips', (tester) async {
      await pump(
        tester,
        BlocProvider(
          create: (_) => TripsCubit(driver)..load(),
          child: TripsScreen(onOpenTripDetails: (_) {}),
        ),
      );

      expect(find.text('لا توجد رحلات مطابقة'), findsOneWidget);
    });

    testWidgets('error state offers a retry', (tester) async {
      driver.tripsFailure = const NetworkFailure('لا يوجد اتصال بالإنترنت');
      await pump(
        tester,
        BlocProvider(
          create: (_) => TripsCubit(driver)..load(),
          child: TripsScreen(onOpenTripDetails: (_) {}),
        ),
      );

      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);

      driver.tripsFailure = null;
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 1, number: 'TRP-000105', status: 'scheduled'),
        ),
      ];
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('رحلة TRP-000105'), findsOneWidget);
    });

    testWidgets('status filter narrows the list', (tester) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 1, number: 'TRP-000105', status: 'scheduled'),
        ),
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000104', status: 'completed'),
        ),
      ];
      await pump(
        tester,
        BlocProvider(
          create: (_) => TripsCubit(driver)..load(),
          child: TripsScreen(onOpenTripDetails: (_) {}),
        ),
      );

      final completedChip = find.ancestor(
        of: find.textContaining('منجزة'),
        matching: find.byType(ChoiceChip),
      );
      await tester.ensureVisible(completedChip);
      await tester.pumpAndSettle();
      await tester.tap(completedChip);
      await tester.pumpAndSettle();

      expect(find.text('رحلة TRP-000105'), findsNothing);
      expect(find.text('رحلة TRP-000104 • اليوم'), findsOneWidget);
    });
  });

  group('Driver shipment check («تم»)', () {
    testWidgets(
      'source: details code → select all → «تم» sends driver_checked, '
      'keeper departs (no driver depart)',
      (tester) async {
        driver.tripsData = [
          tripFromJson(
            tripJson(
              id: 1,
              number: 'TRP-000105',
              status: 'scheduled',
              withShipments: true,
              tripCode: kTripOtp,
            ),
          ),
        ];
        await pump(tester, const TripDetailsScreen(tripId: 1));

        expect(find.text('تفاصيل الرحلة'), findsWidgets);
        // The ONE trip code, plain row + copy icon (customer design).
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('trip-code-banner')),
          200,
        );
        expect(find.byKey(const ValueKey('trip-code-banner')), findsOneWidget);
        expect(find.byTooltip('نسخ الرمز'), findsOneWidget);
        expect(find.textContaining('رمز الرحلة'), findsOneWidget);
        expect(find.textContaining(kTripOtp), findsOneWidget);
        expect(find.text('YB-12501'), findsOneWidget);

        await tester.scrollUntilVisible(find.text('التحقق من الشحنات'), 200);
        await tester.ensureVisible(find.text('التحقق من الشحنات'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('التحقق من الشحنات'));
        await tester.pumpAndSettle();

        expect(find.text('التحقق من الشحنات'), findsWidgets);
        expect(find.text('فحص فرع الإرسال'), findsOneWidget);
        expect(find.textContaining(kTripOtp), findsOneWidget);
        expect(find.text('تم التحقق من 0 من 3'), findsOneWidget);
        final doneButton = find.widgetWithText(ElevatedButton, 'تم');
        expect(tester.widget<ElevatedButton>(doneButton).onPressed, isNull);

        // «تحديد الكل» ticks every shipment at once.
        await tester.tap(find.text('تحديد الكل'));
        await tester.pump();
        expect(find.text('تم التحقق من 3 من 3'), findsOneWidget);
        expect(tester.widget<ElevatedButton>(doneButton).onPressed, isNotNull);

        await tester.tap(doneButton);
        await tester.pumpAndSettle();

        // Sent to the server; the driver did NOT depart himself.
        expect(driver.driverChecks, hasLength(1));
        expect(driver.driverChecks.single.id, 1);
        expect(driver.driverChecks.single.stage, DriverCheckStage.source);
        expect(driver.driverChecks.single.shipmentIds, hasLength(3));
        expect(driver.departedIds, isEmpty);

        // Back on the details: checked, waiting for the source keeper.
        expect(find.text('تم فحص الشحنات'), findsOneWidget);
        expect(find.text('بانتظار أمين مخزن فرع الإرسال'), findsOneWidget);
        expect(find.textContaining(kTripOtp), findsOneWidget);
      },
    );

    testWidgets('a failed «تم» stays on the checklist with the error', (
      tester,
    ) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(
            id: 1,
            number: 'TRP-000105',
            status: 'scheduled',
            shipmentsCount: 1,
            withShipments: true,
            tripCode: kTripOtp,
          ),
        ),
      ];
      driver.driverCheckFailure = const ServerFailure(
        'The driver has not checked the shipments yet.',
        fieldErrors: {
          'status': ['The driver has not checked the shipments yet.'],
        },
      );
      await pump(tester, const TripDetailsScreen(tripId: 1));

      await tester.scrollUntilVisible(find.text('التحقق من الشحنات'), 200);
      await tester.ensureVisible(find.text('التحقق من الشحنات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التحقق من الشحنات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تحديد الكل'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'تم'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('لم يتم تأكيد فحص الشحنات بعد'),
        findsOneWidget,
      );
      expect(driver.driverChecks, isEmpty);
      expect(driver.departedIds, isEmpty);
    });

    testWidgets('destination: same check + same code, no self-arrive', (
      tester,
    ) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(
            id: 2,
            number: 'TRP-000106',
            status: 'in_progress',
            withShipments: true,
            tripCode: kTripOtp,
          ),
        ),
      ];
      await pump(tester, const TripDetailsScreen(tripId: 2));

      expect(find.text('قيد الإنجاز'), findsWidgets);
      expect(find.textContaining(kTripOtp), findsOneWidget);
      expect(
        find.text('اعرض نفس الرمز على أمين مخزن فرع التسليم'),
        findsOneWidget,
      );
      expect(find.text('إنهاء الرحلة / الوصول'), findsNothing);

      await tester.scrollUntilVisible(find.text('التحقق من الشحنات'), 200);
      await tester.ensureVisible(find.text('التحقق من الشحنات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التحقق من الشحنات'));
      await tester.pumpAndSettle();
      expect(find.text('فحص فرع التسليم'), findsOneWidget);
      await tester.tap(find.text('تحديد الكل'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'تم'));
      await tester.pumpAndSettle();

      expect(driver.driverChecks.single.stage, DriverCheckStage.destination);
      expect(driver.arrivedIds, isEmpty);
      expect(find.text('بانتظار أمين مخزن فرع التسليم'), findsOneWidget);
    });
  });

  group('Vehicles', () {
    testWidgets('renders my vehicles from GET /driver/vehicle', (tester) async {
      driver.vehiclesData = const [
        Vehicle(
          id: 11,
          model: 'Toyota Hiace',
          plateNumber: '12345',
          maxLoadKg: 1200,
          type: VehicleType.van,
          status: VehicleStatus.active,
        ),
      ];
      await pump(
        tester,
        BlocProvider(
          create: (_) => VehiclesCubit(driver)..load(),
          child: const VehiclesScreen(),
        ),
      );

      expect(find.textContaining('مركباتي المسجلة'), findsOneWidget);
      expect(find.text('Toyota Hiace'), findsOneWidget);
      expect(find.text('فان • لوحة 12345'), findsOneWidget);
      expect(find.text('حمولة 1200 كجم'), findsOneWidget);
      expect(find.text('تعمل'), findsWidgets);
    });

    testWidgets('honest empty state when no vehicle is registered', (
      tester,
    ) async {
      await pump(
        tester,
        BlocProvider(
          create: (_) => VehiclesCubit(driver)..load(),
          child: const VehiclesScreen(),
        ),
      );

      expect(find.textContaining('لا توجد مركبات مسجلة باسمك'), findsOneWidget);
    });
  });

  group('Notifications', () {
    testWidgets('entering marks all read automatically, no buttons', (
      tester,
    ) async {
      notifications.items = [
        AppNotification(
          id: 1,
          title: 'لديك رحلة توصيل جديدة',
          body: 'رحلة توصيل من فرع صنعاء إلى فرع تعز برقم TRP-000105',
          isRead: false,
          createdAt: DateTime.now(),
        ),
        AppNotification(
          id: 2,
          title: 'تنبيه صيانة',
          body: 'موعد صيانة المركبة اقترب',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      ];
      await pump(
        tester,
        NotificationsScreen(cubit: NotificationsCubit(notifications)..load()),
      );

      expect(find.text('لديك رحلة توصيل جديدة'), findsOneWidget);
      // Customer design: entering marked everything read; there
      // is no mark-all or per-row mark-read button anywhere.
      expect(notifications.markAllReadCalls, 1);
      expect(notifications.unreadCount, 0);
      expect(find.byTooltip('تحديد الكل كمقروء'), findsNothing);
      expect(find.byTooltip('تعليم كمقروء'), findsNothing);
      expect(find.byIcon(Icons.done_all), findsNothing);
      expect(find.byIcon(Icons.check), findsNothing);
    });

    testWidgets('the trip notification shows its code with a copy icon only', (
      tester,
    ) async {
      notifications.items = [
        AppNotification(
          id: 1,
          title: 'بدأت الرحلة TRP-000105',
          body:
              'رمز الرحلة: $kTripOtp. أظهر هذا الرمز عند استلام الشحنات '
              'من فرع الإرسال وعند تسليمها في فرع التسليم.',
          isRead: false,
          createdAt: DateTime.now(),
        ),
        AppNotification(
          id: 2,
          title: 'تنبيه صيانة',
          body: 'موعد صيانة المركبة اقترب',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      ];
      await pump(
        tester,
        NotificationsScreen(cubit: NotificationsCubit(notifications)..load()),
      );

      expect(find.text('بدأت الرحلة TRP-000105'), findsOneWidget);
      expect(find.byKey(const ValueKey('trip-otp-chip')), findsOneWidget);
      // Only a copy icon beside the code in the body: no code
      // card/banner, no arrow on the notification card.
      expect(find.byTooltip('نسخ الرمز'), findsOneWidget);
      expect(find.textContaining(kTripOtp), findsWidgets);
      expect(find.text('رحلة TRP-000105'), findsOneWidget);
    });

    testWidgets('empty state when there are no notifications', (tester) async {
      await pump(
        tester,
        NotificationsScreen(cubit: NotificationsCubit(notifications)..load()),
      );

      expect(find.text('لا توجد إشعارات بعد'), findsOneWidget);
    });
  });
}
