import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/errors/error_messages.dart';
import 'package:ydan_biad_driver/core/widgets/info_icon_button.dart';

/// Ahmed (2026-12-29): no detailed explanations written under
/// cards/titles — an info icon at the left of the card opens the
/// explanation; and no backend/database/table/server mentions in
/// user-facing text, plain wording only.
void main() {
  setUp(() => ErrorMessageLocale.languageCode = 'ar');

  testWidgets('info icon opens the explanation in a dialog', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Expanded(child: Text('بطاقة')),
              InfoIconButton(title: 'حالة الرحلة', body: 'شرح مفصل هنا'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('شرح مفصل هنا'), findsNothing);
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.text('حالة الرحلة'), findsOneWidget);
    expect(find.text('شرح مفصل هنا'), findsOneWidget);
    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();
    expect(find.text('شرح مفصل هنا'), findsNothing);
  });

  test('error texts name no server or internal part', () {
    for (final text in [
      ErrorMessages.server,
      ErrorMessages.timeout,
      ErrorMessages.secureConnection,
      ErrorMessages.cache,
    ]) {
      expect(text, isNot(contains('خادم')), reason: text);
      expect(text.toLowerCase(), isNot(contains('server')), reason: text);
    }
    ErrorMessageLocale.languageCode = 'en';
    for (final text in [
      ErrorMessages.server,
      ErrorMessages.timeout,
      ErrorMessages.secureConnection,
      ErrorMessages.cache,
    ]) {
      expect(text.toLowerCase(), isNot(contains('server')), reason: text);
      expect(text.toLowerCase(), isNot(contains('storage')), reason: text);
    }
  });

  test('a message naming internal parts never passes through raw', () {
    expect(ErrorMessages.backendInUiLanguage('حدث خطأ في الخادم'), isNull);
    expect(ErrorMessages.backendInUiLanguage('خطأ في قاعدة البيانات'), isNull);
    expect(
      ErrorMessages.backendInUiLanguage('Database connection failed'),
      isNull,
    );
    expect(
      ErrorMessages.backendInUiLanguage('Internal Server Error'),
      isNull,
    );
    // Field-error translation of the same texts stays plain.
    expect(
      ErrorMessages.knownBackendArabic('Database connection failed'),
      'حدث خطأ، حاول لاحقاً.',
    );
    // A plain Arabic refusal still passes through as-is.
    expect(
      ErrorMessages.backendInUiLanguage('هذه الشحنة ملغاة مسبقاً.'),
      'هذه الشحنة ملغاة مسبقاً.',
    );
  });

  test('plainWording replaces internal mentions, keeps the rest', () {
    expect(
      ErrorMessages.plainWording('رمز الرحلة: 482916 من الخادم'),
      'رمز الرحلة: 482916 من النظام',
    );
    expect(
      ErrorMessages.plainWording('حدث خطأ في قاعدة البيانات'),
      'حدث خطأ في النظام',
    );
    expect(
      ErrorMessages.plainWording('Server: trip 12 ready'),
      'System: trip 12 ready',
    );
  });
}
