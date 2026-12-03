// Visual verification at phone size (360x800): renders the main
// driver screens to golden PNGs under test/goldens/, driven by
// fake repositories returning fixture data in the backend's shape.
// Generate with: flutter test --update-goldens test/screenshots_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/config/app_config.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/features/auth/auth.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/theme/presentation/cubit/theme_cubit.dart';

import 'fakes.dart';

void main() {
  setUpAll(() async {
    final fakes = await registerTestDependencies();
    fakes.auth.sessionUser = kDriverUser;
    fakes.driver.tripsData = [
      tripFromJson(
        tripJson(
          id: 1,
          number: 'TRP-000105',
          status: 'scheduled',
          withShipments: true,
        ),
      ),
      tripFromJson(
        tripJson(id: 2, number: 'TRP-000106', status: 'in_progress'),
      ),
      tripFromJson(
        tripJson(id: 3, number: 'TRP-000104', status: 'completed'),
      ),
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
        status: VehicleStatus.maintenance,
      ),
    ];
  });

  Future<void> shot(WidgetTester tester, Widget home, String name) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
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
          themeMode: ThemeMode.light,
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
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('shot: home', (tester) async {
    await shot(tester, const HomeShell(), '01-home');
  });

  testWidgets('shot: trip details', (tester) async {
    await shot(tester, const TripDetailsScreen(tripId: 1), '02-trip-details');
  });

  testWidgets('shot: shipment verification', (tester) async {
    await shot(
      tester,
      const ShipmentVerificationScreen(tripId: 1),
      '03-verification',
    );
  });

  testWidgets('shot: vehicles', (tester) async {
    await shot(tester, const HomeShell(initialIndex: 2), '04-vehicles');
  });

  testWidgets('shot: trips', (tester) async {
    await shot(tester, const HomeShell(initialIndex: 3), '05-trips');
  });

  testWidgets('shot: profile', (tester) async {
    await shot(tester, const HomeShell(initialIndex: 4), '06-profile');
  });
}
