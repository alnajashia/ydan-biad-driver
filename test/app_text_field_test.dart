import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/widgets/app_text_field.dart';

void main() {
  Future<void> pumpField(WidgetTester tester, {required bool obscure}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppTextField(
            label: obscure ? 'كلمة المرور' : 'رقم الهاتف',
            obscureText: obscure,
          ),
        ),
      ),
    );
  }

  bool fieldObscured(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).obscureText;

  testWidgets('password field gets an eye toggle that flips obscureText', (
    tester,
  ) async {
    await pumpField(tester, obscure: true);

    // Starts obscured, eye shown automatically — no suffix wiring.
    expect(fieldObscured(tester), isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.byTooltip('إظهار كلمة المرور'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();

    expect(fieldObscured(tester), isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(find.byTooltip('إخفاء كلمة المرور'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    expect(fieldObscured(tester), isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });

  testWidgets('plain field has no eye toggle', (tester) async {
    await pumpField(tester, obscure: false);

    expect(fieldObscured(tester), isFalse);
    expect(find.byType(IconButton), findsNothing);
    expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);
    expect(find.byIcon(Icons.visibility_outlined), findsNothing);
  });
}
