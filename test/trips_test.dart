import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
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
    testWidgets('renders scheduled + completed trips from the API',
        (tester) async {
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
      expect(find.text('تبدأ قريباً'), findsOneWidget);
      expect(find.text('رحلات سابقة (مكتملة)'), findsOneWidget);
      expect(find.text('رحلة TRP-000104 • اليوم'), findsOneWidget);
      expect(find.text('مكتملة'), findsWidgets);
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
        of: find.textContaining('مكتملة'),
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

  group('Depart flow', () {
    testWidgets('details → verify shipments → depart → success',
        (tester) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(
            id: 1,
            number: 'TRP-000105',
            status: 'scheduled',
            withShipments: true,
          ),
        ),
      ];
      await pump(tester, const TripDetailsScreen(tripId: 1));

      expect(find.text('تفاصيل الرحلة'), findsWidgets);
      expect(find.text('صنعاء'), findsOneWidget);
      expect(find.text('تعز'), findsOneWidget);
      expect(find.text('3 شحنة'), findsWidgets);
      expect(find.text('YB-12501'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.widgetWithText(ElevatedButton, 'بدء'),
        200,
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'بدء'));
      await tester.pumpAndSettle();

      // Verification checklist for the trip's real shipments.
      expect(find.text('التحقق من الشحنات'), findsWidgets);
      expect(find.text('تم التحقق من 0 من 3'), findsOneWidget);
      final verifyButton = find.widgetWithText(ElevatedButton, 'تم التحقق');
      expect(tester.widget<ElevatedButton>(verifyButton).onPressed, isNull);

      for (final code in ['YB-12501', 'YB-12502', 'YB-12503']) {
        await tester.tap(find.text(code));
        await tester.pump();
      }
      expect(find.text('تم التحقق من 3 من 3'), findsOneWidget);
      expect(
        tester.widget<ElevatedButton>(verifyButton).onPressed,
        isNotNull,
      );

      await tester.tap(verifyButton);
      await tester.pumpAndSettle();
      // Confirmation before the actual depart call.
      expect(find.textContaining('بدء الرحلة الآن؟'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'بدء الرحلة'));
      await tester.pumpAndSettle();

      expect(driver.departedIds, [1]);
      expect(driver.departOtpCodes[1], kTripOtp);
      expect(find.text('تم التحقق من الشحنات وبدأت الرحلة'), findsOneWidget);

      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();

      // The details screen replaced itself with the success page,
      // showing the ONE trip OTP prominently.
      expect(find.text('بدأت الرحلة بنجاح'), findsOneWidget);
      expect(find.text('رمز الرحلة'), findsOneWidget);
      expect(find.text(kTripOtp), findsOneWidget);
      expect(
        find.text('اعرض هذا الرمز على أمين مخزن فرع المصدر'),
        findsOneWidget,
      );
      expect(find.text('إنهاء'), findsOneWidget);

      // The OTP is persisted in secure storage for the handover
      // and the later arrive step.
      expect(await sl<TripOtpStore>().readOtp(1), kTripOtp);
    });

    testWidgets('a 422 on depart is surfaced (translated) in verification',
        (tester) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(
            id: 1,
            number: 'TRP-000105',
            status: 'scheduled',
            shipmentsCount: 1,
            withShipments: true,
          ),
        ),
      ];
      driver.departFailure = const ServerFailure(
        'Only a scheduled trip can depart.',
        fieldErrors: {
          'status': ['Only a scheduled trip can depart.'],
        },
      );
      await pump(tester, const TripDetailsScreen(tripId: 1));

      await tester.tap(find.widgetWithText(ElevatedButton, 'بدء'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('YB-12501'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'تم التحقق'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'بدء الرحلة'));
      await tester.pumpAndSettle();

      expect(find.textContaining('لا يمكن بدء الرحلة'), findsOneWidget);
      expect(driver.departedIds, isEmpty);
    });
  });

  group('Arrive flow', () {
    testWidgets('in-progress trip: confirm arrive → success',
        (tester) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000106', status: 'in_progress'),
        ),
      ];
      await pump(tester, const TripDetailsScreen(tripId: 2));

      expect(find.text('قيد الإنجاز'), findsWidgets);
      await tester.tap(find.text('إنهاء الرحلة / الوصول'));
      await tester.pumpAndSettle();
      // The confirm dialog asks for the trip OTP; no stored code
      // yet, so the field starts empty and confirm is disabled.
      expect(find.text('رمز الرحلة'), findsOneWidget);
      final confirm = find.widgetWithText(ElevatedButton, 'تأكيد الوصول');
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextField).first, kTripOtp);
      await tester.pump();
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNotNull);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(driver.arrivedIds, [2]);
      expect(driver.arrivedCodes, [kTripOtp]);
      expect(find.text('اكتملت الرحلة بنجاح'), findsOneWidget);
      expect(
        find.text('تم تسليم 3 شحنة لأمين مخزن فرع الوجهة بنجاح.'),
        findsOneWidget,
      );
    });

    testWidgets('arrive code is prefilled from the stored trip OTP',
        (tester) async {
      await sl<TripOtpStore>().saveOtp(2, kTripOtp);
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000106', status: 'in_progress'),
        ),
      ];
      await pump(tester, const TripDetailsScreen(tripId: 2));

      // The in-progress details show the «waiting for handover»
      // state with the code the driver shows at the branch.
      expect(
        find.text('بانتظار تسليم الشحنات من أمين مخزن فرع المصدر'),
        findsOneWidget,
      );
      expect(find.text(kTripOtp), findsOneWidget);

      // The handover card pushes the arrive button below the
      // lazily-built area — scroll it into view before tapping.
      await tester.scrollUntilVisible(
        find.text('إنهاء الرحلة / الوصول'),
        200,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('إنهاء الرحلة / الوصول'));
      await tester.pumpAndSettle();
      // The stored code is prefilled across the six digit boxes.
      final boxes = tester
          .widgetList<TextField>(find.byType(TextField))
          .map((field) => field.controller?.text ?? '')
          .join();
      expect(boxes, kTripOtp);
      await tester.tap(find.widgetWithText(ElevatedButton, 'تأكيد الوصول'));
      await tester.pumpAndSettle();

      expect(driver.arrivedIds, [2]);
      expect(driver.arrivedCodes, [kTripOtp]);
      expect(find.text('اكتملت الرحلة بنجاح'), findsOneWidget);
      // The code is spent: the stored copy is dropped.
      expect(await sl<TripOtpStore>().readOtp(2), isNull);
    });

    testWidgets('a 422 on arrive stays on the details with the message',
        (tester) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000106', status: 'in_progress'),
        ),
      ];
      driver.arriveFailure = const ServerFailure(
        'Only an in-progress trip can arrive.',
        fieldErrors: {
          'status': ['Only an in-progress trip can arrive.'],
        },
      );
      await pump(tester, const TripDetailsScreen(tripId: 2));

      await tester.tap(find.text('إنهاء الرحلة / الوصول'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, kTripOtp);
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'تأكيد الوصول'));
      await tester.pumpAndSettle();

      expect(find.textContaining('لا يمكن إنهاء الرحلة'), findsOneWidget);
      expect(find.text('اكتملت الرحلة بنجاح'), findsNothing);
    });

    testWidgets('a wrong trip OTP (422 on code) is translated to Arabic',
        (tester) async {
      driver.tripsData = [
        tripFromJson(
          tripJson(id: 2, number: 'TRP-000106', status: 'in_progress'),
        ),
      ];
      driver.arriveFailure = const ServerFailure(
        'Verification code is invalid or expired.',
        fieldErrors: {
          'code': ['Verification code is invalid or expired.'],
        },
      );
      await pump(tester, const TripDetailsScreen(tripId: 2));

      await tester.tap(find.text('إنهاء الرحلة / الوصول'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '000000');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'تأكيد الوصول'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('رمز الرحلة غير صحيح أو منتهٍ'),
        findsOneWidget,
      );
      expect(driver.arrivedIds, isEmpty);
      expect(find.text('اكتملت الرحلة بنجاح'), findsNothing);
    });
  });

  group('Vehicles', () {
    testWidgets('renders my vehicles from GET /driver/vehicle',
        (tester) async {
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

      expect(find.text('مركباتي المسجلة'), findsOneWidget);
      expect(find.text('Toyota Hiace'), findsOneWidget);
      expect(find.text('فان • لوحة 12345'), findsOneWidget);
      expect(find.text('حمولة 1200 كجم'), findsOneWidget);
      expect(find.text('نشطة'), findsOneWidget);
    });

    testWidgets('honest empty state when no vehicle is registered',
        (tester) async {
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
    testWidgets('tap marks one read; action marks all read',
        (tester) async {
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
        NotificationsScreen(
          cubit: NotificationsCubit(notifications)..load(),
        ),
      );

      expect(find.text('لديك رحلة توصيل جديدة'), findsOneWidget);
      await tester.tap(find.text('لديك رحلة توصيل جديدة'));
      await tester.pumpAndSettle();
      expect(notifications.markedRead, [1]);

      await tester.tap(find.text('تحديد الكل كمقروء'));
      await tester.pumpAndSettle();
      expect(notifications.markAllReadCalls, 1);
    });

    testWidgets('the depart notification surfaces its trip OTP',
        (tester) async {
      notifications.items = [
        AppNotification(
          id: 1,
          title: 'بدأت الرحلة TRP-000105',
          body:
              'رمز الرحلة: $kTripOtp. أظهر هذا الرمز عند استلام الشحنات '
              'من الفرع المصدر وعند تسليمها في فرع الوجهة.',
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
        NotificationsScreen(
          cubit: NotificationsCubit(notifications)..load(),
        ),
      );

      expect(find.text('بدأت الرحلة TRP-000105'), findsOneWidget);
      expect(find.byKey(const ValueKey('trip-otp-chip')), findsOneWidget);
      expect(find.textContaining('رمز الرحلة: $kTripOtp'), findsWidgets);
    });

    testWidgets('empty state when there are no notifications',
        (tester) async {
      await pump(
        tester,
        NotificationsScreen(
          cubit: NotificationsCubit(notifications)..load(),
        ),
      );

      expect(find.text('لا توجد إشعارات بعد'), findsOneWidget);
    });
  });
}
