import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/offline/cached_data.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
import 'package:ydan_biad_driver/core/theme/app_colors.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/core/utils/result.dart';
import 'package:ydan_biad_driver/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad_driver/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad_driver/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ydan_biad_driver/features/auth/presentation/screens/forgot_password_screen.dart';

/// Save/submit rule (2026-12-20): the button is grey and disabled
/// until the form's required fields are filled, then orange and
/// enabled; after a successful save it goes grey again.
class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => const ResultFailure(ServerFailure('unused'));

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async =>
      const Success('تم إرسال رمز التحقق إلى رقم هاتفك.');

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async => const Success(null);

  @override
  Future<Result<void>> logout() async => const Success(null);

  @override
  Future<Result<CachedData<AppUser>?>> restoreSession() async =>
      const Success(null);
}

Widget _host(Widget screen) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('ar'),
    home: screen,
  );
}

ElevatedButton _submitButton(WidgetTester tester, String label) {
  return tester.widget<ElevatedButton>(
    find.ancestor(of: find.text(label), matching: find.byType(ElevatedButton)),
  );
}

void main() {
  test('disabled primary button is flat grey, enabled is orange', () {
    final style = AppTheme.light.elevatedButtonTheme.style!;
    expect(
      style.backgroundColor!.resolve({WidgetState.disabled}),
      const Color(0xFFD8DADE), // customer disabled grey
    );
    expect(style.backgroundColor!.resolve({}), AppColors.primary);
  });

  testWidgets('change password: grey until filled, grey after save', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(ChangePasswordScreen(repository: _FakeAuthRepository())),
    );
    await tester.pumpAndSettle();

    // Nothing typed yet: disabled (grey).
    expect(_submitButton(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).at(0), 'old-secret-1');
    await tester.pump();
    expect(_submitButton(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).at(1), 'new-secret-1');
    await tester.enterText(find.byType(TextFormField).at(2), 'new-secret-1');
    await tester.pump();
    expect(
      _submitButton(tester, 'حفظ كلمة المرور الجديدة').onPressed,
      isNotNull,
    );

    // Clearing a field greys it again.
    await tester.enterText(find.byType(TextFormField).at(2), '');
    await tester.pump();
    expect(_submitButton(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).at(2), 'new-secret-1');
    await tester.pump();
    await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
    await tester.pumpAndSettle();
    // Success dialog is up and the button behind it is grey again.
    expect(find.text('حسناً'), findsOneWidget);
    expect(_submitButton(tester, 'حفظ كلمة المرور الجديدة').onPressed, isNull);
  });

  testWidgets('forgot password: send-code grey until phone filled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(ForgotPasswordScreen(repository: _FakeAuthRepository())),
    );
    await tester.pumpAndSettle();

    expect(_submitButton(tester, 'إرسال رمز التحقق').onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).first, '777555444');
    await tester.pump();
    expect(_submitButton(tester, 'إرسال رمز التحقق').onPressed, isNotNull);
  });
}
