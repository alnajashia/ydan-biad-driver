import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/app.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/theme/theme_injection.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Injection.init();
    registerThemeDependencies(sl);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pump();
  }

  testWidgets('Home renders greeting and availability toggle flips text',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('مرحباً محمد'), findsOneWidget);
    expect(find.text('سائق وناقل'), findsOneWidget);
    expect(find.text('متاح للعمل'), findsOneWidget);
    expect(find.text('جاهز لاستقبال الرحلات'), findsOneWidget);
    expect(find.text('ملخص الاسبوع'), findsOneWidget);
    expect(find.text('رحلات الاسبوع'), findsOneWidget);
    expect(find.text('مكتملة'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    expect(find.text('غير متاح للعمل'), findsOneWidget);
    expect(find.text('لن تصل إليك رحلات جديدة'), findsOneWidget);
  });

  testWidgets('Tapping the next-trip card opens trip details, بدء opens '
      'verification', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('رحلة #R105').first);
    await tester.pumpAndSettle();

    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(find.text('عمران'), findsOneWidget);
    expect(find.text('أحمد النجاشي'), findsOneWidget);
    expect(find.text('#56789'), findsOneWidget);
    expect(find.text('20 شحنة'), findsOneWidget);

    await tester.tap(find.text('بدء'));
    await tester.pumpAndSettle();

    expect(find.byType(ShipmentVerificationScreen), findsOneWidget);
    expect(find.text('#12525'), findsOneWidget);
    expect(find.text('تم التحقق من 0 من 3'), findsOneWidget);
  });

  testWidgets('Verification button stays disabled until all 3 shipments '
      'are checked, then succeeds back to the shell', (tester) async {
    await pumpApp(tester);

    // Open verification via: next trip → details → بدء.
    await tester.tap(find.text('رحلة #R105').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('بدء'));
    await tester.pumpAndSettle();

    final button = find.widgetWithText(ElevatedButton, 'تم التحقق');
    expect(button, findsOneWidget);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);

    // Check the first two — still disabled.
    await tester.tap(find.text('اجهزة الكترونية').first);
    await tester.pump();
    await tester.tap(find.text('ملابس'));
    await tester.pump();
    expect(find.text('تم التحقق من 2 من 3'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);

    // Check the last one — enabled.
    await tester.tap(find.text('اجهزة الكترونية').last);
    await tester.pump();
    expect(find.text('تم التحقق من 3 من 3'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('تم التحقق من الشحنات وبدأت الرحلة'), findsOneWidget);

    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();

    // Back at the home shell.
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('مرحباً محمد'), findsOneWidget);
  });

  testWidgets('Vehicles: selecting another vehicle and confirming updates '
      'the current vehicle card', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('سيارات'));
    await tester.pumpAndSettle();

    expect(find.byType(VehiclesScreen), findsOneWidget);
    expect(find.text('السيارة المستخدمة حالياً'), findsOneWidget);
    expect(find.text('السيارة المستخدمة الآن'), findsOneWidget);
    // Current card + option card both show the Hiace initially.
    expect(find.text('Toyota Hiace'), findsNWidgets(2));

    await tester.tap(find.text('Toyota Hilux'));
    await tester.pump();
    await tester.tap(find.text('تأكيد تغيير السيارة'));
    await tester.pumpAndSettle();

    // Current card now shows the Hilux; option list still has one too.
    expect(find.text('Toyota Hilux'), findsNWidgets(2));
    expect(find.text('تم تغيير السيارة إلى Toyota Hilux'), findsOneWidget);
  });

  testWidgets('Trips renders the active trip and completed trips',
      (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('رحلاتي'));
    await tester.pumpAndSettle();

    expect(find.byType(TripsScreen), findsOneWidget);
    expect(find.text('الرحلة النشطة / القادمة'), findsOneWidget);
    expect(find.text('تبدأ قريباً'), findsOneWidget);
    expect(find.text('12 شحنة مجدولة'), findsOneWidget);
    expect(find.text('850 كجم'), findsOneWidget);
    expect(find.text('رحلات سابقة (مكتملة)'), findsOneWidget);
    expect(find.text('رحلة #R104 • أمس'), findsOneWidget);
    expect(find.text('رحلة #R103 • 18 سبتمبر'), findsOneWidget);
    expect(find.text('مكتملة'), findsNWidgets(2));
  });

  testWidgets('Profile renders stats and dark-mode switch toggles '
      'ThemeCubit state', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('محمد أحمد'), findsOneWidget);
    expect(find.text('سائق وناقل معتمد'), findsOneWidget);
    expect(find.text('حساب نشط'), findsOneWidget);
    expect(find.text('777 123 456'), findsOneWidget);
    expect(find.text('3 مركبات'), findsOneWidget);
    expect(find.text('48 رحلة'), findsOneWidget);
    expect(find.text('⭐ 4.9'), findsOneWidget);
    expect(find.text('إشعارات الرحلات الجديدة'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      isNot(ThemeMode.dark),
    );

    await tester.ensureVisible(find.text('الوضع الليلي (Dark Mode)'));
    await tester.pumpAndSettle();
    // The dark-mode switch is the second switch on the profile screen.
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });
}
