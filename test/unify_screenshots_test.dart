// Driver-design unification screenshot set (Ahmed, 2026-12-31):
// every changed screen in the customer app's design, flat
// login included, dummy data only. Opt-in:
//   flutter test --dart-define=SCREENSHOTS=true --update-goldens \
//     test/unify_screenshots_test.dart
// Goldens land in ~/workspace/unify-driver-20261231/screenshots/
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/config/app_config.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/auth/auth.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/notifications/domain/entities/app_notification.dart';
import 'package:ydan_biad_driver/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:ydan_biad_driver/features/theme/presentation/cubit/theme_cubit.dart';

import 'fakes.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

Future<void> _loadFonts() async {
  final almarai = FontLoader('Almarai');
  for (final name in [
    'Almarai-Regular',
    'Almarai-Light',
    'Almarai-Bold',
    'Almarai-ExtraBold',
  ]) {
    almarai.addFont(rootBundle.load('assets/fonts/$name.ttf'));
  }
  await almarai.load();
  final icons = File(
    '${Platform.environment['HOME']}/workspace/toolchain/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(await icons.readAsBytes())));
    await loader.load();
  }
}

void main() {
  if (!_enabled) {
    test('screenshots opt-in', () {}, skip: 'pass SCREENSHOTS=true');
    return;
  }

  setUpAll(() async {
    await _loadFonts();
    final fakes = await registerTestDependencies();
    fakes.auth.sessionUser = kDriverUser;
    fakes.driver.tripsData = [
      tripFromJson(
        tripJson(
          id: 1,
          number: 'TRP-000105',
          status: 'scheduled',
          withShipments: true,
          tripCode: '482916',
        ),
      ),
      tripFromJson(
        tripJson(
          id: 2,
          number: 'TRP-000106',
          status: 'in_progress',
          withShipments: true,
          tripCode: '731205',
        ),
      ),
      tripFromJson(tripJson(id: 3, number: 'TRP-000104', status: 'completed')),
    ];
    fakes.driver.vehiclesData = const [
      Vehicle(
        id: 11,
        model: 'Toyota Hiace',
        plateNumber: '12345',
        maxLoadKg: 1200,
        type: VehicleType.van,
        status: VehicleStatus.active,
      ),
      Vehicle(
        id: 12,
        model: 'Toyota Hilux',
        plateNumber: '67890',
        maxLoadKg: 1000,
        type: VehicleType.pickup,
        status: VehicleStatus.inactive,
      ),
    ];
    fakes.notifications.items = [
      AppNotification(
        id: 1,
        title: 'رحلة جديدة TRP-000105',
        body:
            'تم تعيينك لرحلة جديدة. رمز الرحلة: 482916. اعرضه على أمين المخزن.',
        isRead: false,
        createdAt: DateTime.now(),
        tripCode: '482916',
        tripNumber: 'TRP-000105',
      ),
      AppNotification(
        id: 2,
        title: 'تم تفعيل حسابك',
        body: 'حسابك مفعّل الآن',
        isRead: true,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
  });

  Future<void> shot(
    WidgetTester tester,
    Widget home,
    String name, {
    ThemeMode themeMode = ThemeMode.dark,
    double scroll = 0,
    Future<void> Function(WidgetTester)? act,
  }) async {
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => sl<ThemeCubit>()..load()),
          BlocProvider(create: (_) => sl<AuthCubit>()..appStarted()),
        ],
        child: MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        ),
      ),
    );
    await tester.pump();
    // Let bundled images (logo, avatars) really decode.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    if (scroll > 0) {
      await tester.drag(find.byType(ListView).first, Offset(0, -scroll));
      await tester.pump(const Duration(milliseconds: 400));
    }
    if (act != null) await act(tester);
    expect(tester.takeException(), isNull, reason: name);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../screenshots/$name.png'),
    );
  }

  testWidgets('01 login flat dark', (t) async {
    await shot(t, const LoginScreen(), '01_login_flat_dark');
  });
  testWidgets('30 phone error exact', (t) async {
    await shot(
      t,
      const LoginScreen(),
      '30_phone_error_exact',
      act: (tester) async {
        await tester.enterText(find.byType(TextFormField).first, '77783838');
        await tester.enterText(find.byType(TextFormField).at(1), '12345678');
        await tester.pump();
        await tester.tap(find.text('تسجيل الدخول').last);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          find.text('رقم الهاتف ناقص، يجب أن يكون 9 أرقام'),
          findsOneWidget,
        );
      },
    );
  });
  testWidgets('02 login flat light', (t) async {
    await shot(
      t,
      const LoginScreen(),
      '02_login_flat_light',
      themeMode: ThemeMode.light,
    );
  });
  testWidgets('03 forgot password', (t) async {
    await shot(t, const ForgotPasswordScreen(), '03_forgot_password');
  });
  testWidgets('04 change password', (t) async {
    await shot(t, const ChangePasswordScreen(), '04_change_password');
  });
  testWidgets('05 home dark', (t) async {
    await shot(t, const HomeShell(), '05_home_dark');
  });
  testWidgets('06 home light', (t) async {
    await shot(
      t,
      const HomeShell(),
      '06_home_light',
      themeMode: ThemeMode.light,
    );
  });
  testWidgets('07 shipments verification tab', (t) async {
    await shot(t, const HomeShell(initialIndex: 1), '07_shipments_tab');
  });
  testWidgets('08 vehicles', (t) async {
    await shot(t, const HomeShell(initialIndex: 2), '08_vehicles');
  });
  testWidgets('09 trips', (t) async {
    await shot(t, const HomeShell(initialIndex: 3), '09_trips');
  });
  testWidgets('10 account dark', (t) async {
    await shot(t, const HomeShell(initialIndex: 4), '10_account_dark');
  });
  testWidgets('11 account light', (t) async {
    await shot(
      t,
      const HomeShell(initialIndex: 4),
      '11_account_light',
      themeMode: ThemeMode.light,
    );
  });
  testWidgets('12 notifications', (t) async {
    await shot(t, const NotificationsScreen(), '12_notifications');
  });
  testWidgets('13 trip details', (t) async {
    await shot(t, const TripDetailsScreen(tripId: 1), '13_trip_details');
  });
  testWidgets('14 shipment verification', (t) async {
    await shot(
      t,
      const ShipmentVerificationScreen(tripId: 1),
      '14_shipment_verification',
    );
  });
  testWidgets('15 vehicle form add', (t) async {
    await shot(
      t,
      VehicleFormScreen.add(cubit: sl<VehiclesCubit>()..load()),
      '15_vehicle_form',
    );
  });
  testWidgets('16 trip success departed', (t) async {
    await shot(
      t,
      TripSuccessScreen(
        trip: tripFromJson(
          tripJson(id: 1, number: 'TRP-000105', status: 'in_progress'),
        ),
        kind: TripSuccessKind.departed,
        otpCode: '482916',
      ),
      '16_trip_success',
    );
  });
}
