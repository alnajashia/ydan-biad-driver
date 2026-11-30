// Visual verification at phone size (360x800): renders every home
// feature screen to a golden PNG under test/goldens/.
// Generate with: flutter test --update-goldens test/screenshots_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/core/config/app_config.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/theme/presentation/cubit/theme_cubit.dart';
import 'package:ydan_biad_driver/features/theme/theme_injection.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Injection.init();
    registerThemeDependencies(sl);
  });

  Future<void> shot(WidgetTester tester, Widget home, String name) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => sl<ThemeCubit>()..load(),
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
    await shot(tester, const TripDetailsScreen(), '02-trip-details');
  });

  testWidgets('shot: shipment verification', (tester) async {
    await shot(tester, const ShipmentVerificationScreen(), '03-verification');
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
