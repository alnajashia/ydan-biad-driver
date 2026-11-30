import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ydan_biad_driver/app.dart';
import 'package:ydan_biad_driver/core/di/injection.dart';
import 'package:ydan_biad_driver/features/theme/theme_injection.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Injection.init();
    registerThemeDependencies(sl);
  });

  testWidgets('App boots into the driver home shell (Home feature)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const YdanBiadApp());
    await tester.pump();

    expect(find.text('الرئيسية'), findsWidgets);
    expect(find.text('مرحباً محمد'), findsOneWidget);
    expect(find.text('متاح للعمل'), findsOneWidget);
    expect(find.text('الرحلة القادمة'), findsOneWidget);
  });
}
