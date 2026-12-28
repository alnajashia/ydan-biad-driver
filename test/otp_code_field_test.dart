import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/core/widgets/otp_code_field.dart';

void main() {
  Future<TextEditingController> pumpField(
    WidgetTester tester, {
    String initial = '',
    String? errorText,
    bool dark = false,
    ValueChanged<String>? onCompleted,
  }) async {
    final controller = TextEditingController(text: initial);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: OtpCodeField(
              label: 'رمز التحقق',
              controller: controller,
              errorText: errorText,
              onCompleted: onCompleted,
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  Finder box(int index) => find.byType(TextField).at(index);

  String boxText(WidgetTester tester, int index) =>
      tester.widget<TextField>(box(index)).controller!.text;

  bool boxFocused(WidgetTester tester, int index) =>
      tester.widget<TextField>(box(index)).focusNode!.hasFocus;

  testWidgets('six square boxes, typing advances to the next box', (
    tester,
  ) async {
    final controller = await pumpField(tester);

    expect(find.byType(TextField), findsNWidgets(6));
    final size = tester.getSize(box(0));
    expect(size.width, size.height, reason: 'digit boxes are square');

    await tester.enterText(box(0), '4');
    await tester.pump();
    expect(boxText(tester, 0), '4');
    expect(boxFocused(tester, 1), isTrue);
    expect(controller.text, '4');

    // The keyboard now feeds the second box without another tap.
    tester.testTextInput.enterText('8');
    await tester.pump();
    expect(boxText(tester, 1), '8');
    expect(boxFocused(tester, 2), isTrue);
    expect(controller.text, '48');
  });

  testWidgets('backspace on an empty box steps back and clears', (
    tester,
  ) async {
    final controller = await pumpField(tester);
    await tester.enterText(box(0), '48');
    await tester.pump();
    expect(controller.text, '48');
    expect(boxFocused(tester, 2), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controller.text, '4');
    expect(boxText(tester, 1), isEmpty);
    expect(boxFocused(tester, 1), isTrue);
  });

  testWidgets('pasting a whole code spreads it and completes once', (
    tester,
  ) async {
    final completed = <String>[];
    final controller = await pumpField(tester, onCompleted: completed.add);

    await tester.enterText(box(0), '482916');
    await tester.pump();
    expect(controller.text, '482916');
    for (var i = 0; i < 6; i++) {
      expect(boxText(tester, i), '482916'[i]);
    }
    expect(completed, ['482916']);
  });

  testWidgets('Arabic-Indic digits are normalised', (tester) async {
    final controller = await pumpField(tester);
    await tester.enterText(box(0), '٤٨٢٩١٦');
    await tester.pump();
    expect(controller.text, '482916');
  });

  testWidgets('prefill shows in the boxes and external clear empties them', (
    tester,
  ) async {
    final controller = await pumpField(tester, initial: '482916');
    expect(boxText(tester, 0), '4');
    expect(boxText(tester, 5), '6');

    controller.clear();
    await tester.pump();
    expect(boxText(tester, 0), isEmpty);
    expect(boxText(tester, 5), isEmpty);
  });

  testWidgets('error text renders under the boxes in dark mode too', (
    tester,
  ) async {
    await pumpField(
      tester,
      dark: true,
      errorText: 'رمز التحقق غير صحيح، تأكد من الأرقام وحاول مجدداً',
    );
    expect(find.text('رمز التحقق'), findsOneWidget);
    expect(
      find.text('رمز التحقق غير صحيح، تأكد من الأرقام وحاول مجدداً'),
      findsOneWidget,
    );
    final size = tester.getSize(box(0));
    expect(size.width, size.height);
  });
}
