import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/app.dart';

import 'fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeDriverRepository driver;

  setUpAll(() async {
    final fakes = await registerTestDependencies();
    auth = fakes.auth;
    driver = fakes.driver;
  });

  setUp(() {
    auth.sessionUser = kDriverUser;
    clearMockSecureStorage();
    driver.tripsFailure = null;
    driver.tripsData = [
      tripFromJson(tripJson(id: 1, number: 'TRP-000105', status: 'scheduled')),
      tripFromJson(tripJson(id: 2, number: 'TRP-000104', status: 'completed')),
    ];
    driver.vehiclesData = const [];
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pumpAndSettle();
  }

  testWidgets('Home greets the driver and shows the real next trip', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('مرحباً محمد السائق'), findsOneWidget);
    expect(find.text('سائق وناقل'), findsOneWidget);
    expect(find.text('متاح للعمل'), findsOneWidget);
    expect(find.text('ملخص الاسبوع'), findsOneWidget);
    expect(find.text('رحلات الاسبوع'), findsOneWidget);
    // Both fixture trips were created this week; one completed.
    expect(find.text('2'), findsWidgets);
    expect(find.text('الرحلة القادمة'), findsOneWidget);
    expect(find.text('رحلة TRP-000105'), findsOneWidget);
    expect(find.text('صنعاء'), findsWidgets);
    expect(find.text('تعز'), findsWidgets);
    expect(find.text('3 شحنات'), findsOneWidget);
  });

  testWidgets('Availability toggle flips its text', (tester) async {
    await pumpApp(tester);

    expect(find.text('جاهز لاستقبال الرحلات'), findsNothing);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    expect(find.text('غير متاح للعمل'), findsOneWidget);
    // The explanation is not written under the card (Ahmed,
    // 2026-12-29): it opens from the info icon instead.
    expect(find.textContaining('لن تصل إليك رحلات جديدة'), findsNothing);
    await tester.tap(find.byIcon(Icons.info_outline).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('لن تصل إليك رحلات جديدة'), findsOneWidget);
  });

  testWidgets('Home tasks list shows active trips before completed ones', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('مهامي'), findsOneWidget);
    // The scheduled trip and the completed trip both appear as
    // task rows (bare trip numbers, not the next-trip card text).
    expect(find.text('TRP-000105'), findsOneWidget);
    expect(find.text('TRP-000104'), findsOneWidget);
    final activeTop = tester.getTopLeft(find.text('TRP-000105')).dy;
    final doneTop = tester.getTopLeft(find.text('TRP-000104')).dy;
    expect(activeTop, lessThan(doneTop));
    expect(find.text('لم تُنجز'), findsWidgets);
    expect(find.text('منجزة'), findsWidgets);
  });

  testWidgets('Home shows an honest empty state when no trip is upcoming', (
    tester,
  ) async {
    driver.tripsData = [
      tripFromJson(tripJson(id: 2, number: 'TRP-000104', status: 'completed')),
    ];
    await pumpApp(tester);

    expect(find.text('لا توجد رحلة قادمة حالياً'), findsOneWidget);
  });

  testWidgets('Profile shows the real user and stats, logout returns '
      'to login', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('bottom-nav-icon-4')));
    await tester.pumpAndSettle();

    expect(find.text('محمد أحمد السائق'), findsOneWidget);
    expect(find.text('سائق وناقل معتمد'), findsOneWidget);
    expect(find.text('حساب نشط'), findsOneWidget);
    expect(find.text('777 123 456'), findsWidgets); // identity card + data row
    expect(find.text('0 مركبات'), findsOneWidget);
    expect(find.text('رحلتان'), findsOneWidget);

    // The security section (change password) sits above logout,
    // so both are below the fold now — scroll them into view.
    await tester.scrollUntilVisible(find.text('تغيير كلمة المرور'), 200);
    expect(find.text('تغيير كلمة المرور'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('تسجيل الخروج'), 200);
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    // Confirmation dialog first.
    expect(find.text('تسجيل الخروج'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
    await tester.pumpAndSettle();

    expect(auth.logoutCalls, greaterThan(0));
    expect(find.text('تسجيل الدخول'), findsWidgets);
  });
}
