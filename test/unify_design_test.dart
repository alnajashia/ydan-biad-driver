// Customer-design unification (Ahmed, 2026-12-31): flat login
// with the modern logo (no card/popup), pill bottom nav with
// the circular action button at the far left, selected tab
// label only.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/core/theme/app_colors.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/features/auth/auth.dart';
import 'package:ydan_biad_driver/features/home/presentation/widgets/driver_bottom_nav.dart';
import 'package:ydan_biad_driver/features/theme/presentation/cubit/theme_cubit.dart';

import 'fakes.dart';

void main() {
  setUpAll(() async {
    final fakes = await registerTestDependencies();
    fakes.auth.sessionUser = null;
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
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
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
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
  }

  testWidgets('login is flat: modern logo + title + form, no card', (
    tester,
  ) async {
    await pump(tester, const LoginScreen());

    expect(find.byType(Card), findsNothing);
    final logo = tester.widget<Image>(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'assets/images/logo_ydan_biad.png',
      ),
    );
    expect(logo.width, 96);
    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bottom nav: pill right, circular action left, selected label only',
    (tester) async {
      await pump(
        tester,
        Scaffold(
          body: const SizedBox(),
          bottomNavigationBar: DriverBottomNav(
            currentIndex: 0,
            onTap: (_) {},
            actionIcon: Icons.search,
            actionTooltip: 'بحث في الرحلات',
            onAction: () {},
          ),
        ),
      );

      final bar = find.byKey(const ValueKey('bottom-nav-bar'));
      expect(bar, findsOneWidget);
      // Circular action at the far left, pill to its right.
      final actionCentre = tester.getCenter(find.byTooltip('بحث في الرحلات'));
      expect(actionCentre.dx, lessThan(80));
      expect(tester.getCenter(bar).dx, greaterThan(actionCentre.dx));
      // Selected tab shows its label; unselected tabs icon only.
      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('حسابي'), findsNothing);
      expect(find.text('سيارات'), findsNothing);
      // Phosphor/Tabler SVG icons, five tabs.
      expect(find.byType(SvgPicture), findsWidgets);
      for (var i = 0; i < 5; i++) {
        expect(find.byKey(ValueKey('bottom-nav-icon-$i')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  test('dark theme is the customer near-black palette', () {
    expect(AppColors.backgroundDark, const Color(0xFF101116));
    expect(AppColors.surfaceDark, const Color(0xFF191C25));
    expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.backgroundDark);
    expect(AppColors.primary, const Color(0xFFF05A1A));
  });
}
