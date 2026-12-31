import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/offline/cached_data.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
import 'package:ydan_biad_driver/core/network/api_client.dart';
import 'package:ydan_biad_driver/core/utils/result.dart';
import 'package:ydan_biad_driver/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ydan_biad_driver/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad_driver/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad_driver/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ydan_biad_driver/features/auth/presentation/screens/forgot_password_screen.dart';

/// Records every POST so the payloads can be asserted 1:1 against
/// the backend contract.
class _RecordingApiClient implements ApiClient {
  final List<({String path, Object? data, bool public})> posts = [];

  @override
  Future<Object?> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    bool public = false,
    CancelToken? cancelToken,
    String? idempotencyKey,
  }) async {
    posts.add((path: path, data: data, public: public));
    return {'message': 'تم بنجاح'};
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool public = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async => null;

  @override
  Future<Object?> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool isFormData = false,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async => null;

  @override
  Future<Object?> uploadFile(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? fields,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => null;
}

class _FakeAuthRepository implements AuthRepository {
  Failure? changeFailure;
  final List<String> calls = [];

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async => const ResultFailure(ServerFailure('unused'));

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    calls.add('forgot:$phone');
    return const Success('تم إرسال رمز التحقق إلى رقم هاتفك.');
  }

  @override
  Future<Result<String?>> resetPassword({
    required String phone,
    required String code,
    required String password,
  }) async {
    calls.add('reset:$phone:$code:$password');
    return const Success(null);
  }

  @override
  Future<Result<String?>> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    calls.add('change:$currentPassword:$password');
    if (changeFailure != null) return ResultFailure(changeFailure!);
    return const Success(null);
  }

  @override
  Future<Result<void>> logout() async => const Success(null);

  @override
  Future<Result<CachedData<AppUser>?>> restoreSession() async =>
      const Success(null);
}

Widget _host(Widget screen) {
  return MaterialApp(
    locale: const Locale('ar'),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => screen)),
            child: const Text('افتح'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(_host(screen));
  await tester.tap(find.text('افتح'));
  await tester.pumpAndSettle();
}

void main() {
  group('AuthRemoteDataSource password endpoints', () {
    test(
      'forgot/reset are public, change is authenticated, payloads exact',
      () async {
        final client = _RecordingApiClient();
        final remote = AuthRemoteDataSource(client);

        final forgot = await remote.forgotPassword(phone: '+967 777 555 444');
        final reset = await remote.resetPassword(
          phone: '777555444',
          code: '123456',
          password: 'new-secret-1',
        );
        final change = await remote.changePassword(
          currentPassword: 'old-secret-1',
          password: 'new-secret-1',
        );

        expect(forgot, 'تم بنجاح');
        expect(reset, 'تم بنجاح');
        expect(change, 'تم بنجاح');
        expect(client.posts, hasLength(3));
        expect(client.posts[0].path, '/auth/forgot-password');
        expect(client.posts[0].public, isTrue);
        expect(client.posts[0].data, {'phone': '777555444'});
        expect(client.posts[1].path, '/auth/reset-password');
        expect(client.posts[1].public, isTrue);
        expect(client.posts[1].data, {
          'phone': '777555444',
          'code': '123456',
          'new_password': 'new-secret-1',
          'new_password_confirmation': 'new-secret-1',
        });
        expect(client.posts[2].path, '/me/password');
        expect(client.posts[2].public, isFalse);
        expect(client.posts[2].data, {
          'current_password': 'old-secret-1',
          'new_password': 'new-secret-1',
          'new_password_confirmation': 'new-secret-1',
        });
      },
    );
  });

  group('ForgotPasswordScreen', () {
    testWidgets('phone → SMS code + new password → back to login', (
      tester,
    ) async {
      final repo = _FakeAuthRepository();
      await _open(tester, ForgotPasswordScreen(repository: repo));

      expect(find.text('استعادة كلمة المرور'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '777555444');
      await tester.pump();
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['forgot:777555444']);
      expect(find.text('رمز التحقق'), findsOneWidget);
      // Both password fields carry the eye toggle.
      expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(2));

      // The SMS code goes into the digit boxes (paste spreads it);
      // the two password fields are the remaining form fields.
      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.enterText(find.byType(TextFormField).at(0), 'new-secret-1');
      await tester.enterText(find.byType(TextFormField).at(1), 'different-1');
      await tester.pump();
      await tester.tap(find.text('تعيين كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(find.text('كلمتا المرور غير متطابقتين'), findsOneWidget);
      expect(repo.calls, hasLength(1));

      await tester.enterText(find.byType(TextFormField).at(1), 'new-secret-1');
      await tester.pump();
      await tester.tap(find.text('تعيين كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'reset:777555444:123456:new-secret-1');
      expect(
        find.textContaining('سجّل الدخول الآن بكلمة المرور الجديدة'),
        findsOneWidget,
      );
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();
      expect(find.text('افتح'), findsOneWidget);
    });

    testWidgets('an invalid phone never reaches the backend', (tester) async {
      final repo = _FakeAuthRepository();
      await _open(tester, ForgotPasswordScreen(repository: repo));
      await tester.enterText(find.byType(TextFormField).first, '123');
      await tester.pump();
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      expect(
        find.text('رقم الهاتف ناقص، يجب أن يكون 9 أرقام'),
        findsOneWidget,
      );
    });
  });

  group('ChangePasswordScreen', () {
    testWidgets('server field error shows, then success pops', (tester) async {
      final repo = _FakeAuthRepository()
        ..changeFailure = const ServerFailure(
          'كلمة المرور الحالية غير صحيحة',
          fieldErrors: {
            'current_password': ['كلمة المرور الحالية غير صحيحة'],
          },
        );
      await _open(tester, ChangePasswordScreen(repository: repo));

      expect(find.text('تغيير كلمة المرور'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(3));
      await tester.enterText(find.byType(TextFormField).at(0), 'wrong-pass-1');
      await tester.enterText(find.byType(TextFormField).at(1), 'new-secret-1');
      await tester.enterText(find.byType(TextFormField).at(2), 'new-secret-1');
      await tester.pump();
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);

      repo.changeFailure = null;
      await tester.enterText(find.byType(TextFormField).at(0), 'old-secret-1');
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'change:old-secret-1:new-secret-1');
      expect(find.text('تم تغيير كلمة المرور بنجاح.'), findsOneWidget);
      await tester.tap(find.text('حسناً'));
      await tester.pumpAndSettle();
      expect(find.text('افتح'), findsOneWidget);
    });
  });
}
