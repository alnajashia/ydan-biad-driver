import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/app.dart';

import 'fakes.dart';

void main() {
  late FakeAuthRepository auth;

  setUpAll(() async {
    final fakes = await registerTestDependencies();
    auth = fakes.auth;
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const YdanBiadApp());
    await tester.pumpAndSettle();
  }

  testWidgets('App boots into the login screen when signed out',
      (tester) async {
    auth.sessionUser = null;
    await pumpApp(tester);

    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('أدخل بيانات حساب السائق للمتابعة'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);
  });

  testWidgets('App boots into the driver shell when a session exists',
      (tester) async {
    auth.sessionUser = kDriverUser;
    await pumpApp(tester);

    expect(find.text('الرئيسية'), findsWidgets);
    expect(find.text('مرحباً محمد'), findsOneWidget);
    expect(find.text('متاح للعمل'), findsOneWidget);
  });
}
