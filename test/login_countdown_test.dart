import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/offline/cached_data.dart';
import 'package:ydan_biad_driver/core/errors/dio_error_mapper.dart';
import 'package:ydan_biad_driver/core/errors/error_messages.dart';
import 'package:ydan_biad_driver/core/errors/error_model.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/errors/failure.dart';
import 'package:ydan_biad_driver/core/errors/failure_mapper.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';
import 'package:ydan_biad_driver/core/utils/result.dart';
import 'package:ydan_biad_driver/features/auth/domain/entities/app_user.dart';
import 'package:ydan_biad_driver/features/auth/domain/repositories/auth_repository.dart';
import 'package:ydan_biad_driver/features/auth/domain/usecases/login_usecase.dart';
import 'package:ydan_biad_driver/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ydan_biad_driver/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:ydan_biad_driver/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:ydan_biad_driver/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ydan_biad_driver/features/auth/presentation/screens/login_screen.dart';

/// Backend 429 contract: code=too_many_attempts, Arabic message
/// naming the wait, retry_after_seconds, Retry-After header.
/// The block is per phone; the app tells the duration, counts
/// it down live («حاول بعد X ثانية») with the submit button
/// disabled and grey, and re-enables exactly at zero.
const _rateLimitMessage = 'محاولات كثيرة لهذا الرقم، حاول بعد 3 ثانية.';

class _FakeAuthRepository implements AuthRepository {
  Failure? loginFailure;
  Failure? forgotFailure;
  int loginCalls = 0;
  int forgotCalls = 0;

  @override
  Future<Result<AppUser>> login({
    required String phone,
    required String password,
  }) async {
    loginCalls++;
    return ResultFailure(loginFailure ?? const ServerFailure('unused'));
  }

  @override
  Future<Result<String?>> forgotPassword({required String phone}) async {
    forgotCalls++;
    if (forgotFailure != null) return ResultFailure(forgotFailure!);
    return const Success('تم إرسال رمز التحقق إلى رقم هاتفك.');
  }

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
  // The driver app is Arabic-only with hardcoded strings.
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
  setUp(() => ErrorMessageLocale.languageCode = 'ar');
  tearDown(() => ErrorMessageLocale.languageCode = 'ar');

  group('429 contract parsing', () {
    test('body code + retry_after_seconds are parsed', () {
      final model = ErrorModel.fromResponse(429, {
        'code': 'too_many_attempts',
        'message': _rateLimitMessage,
        'retry_after_seconds': 42,
      });
      expect(model.code, 'too_many_attempts');
      expect(model.retryAfterSeconds, 42);
      expect(model.message, _rateLimitMessage);
    });

    test('Retry-After header is the fallback, body wins', () {
      DioException dioError(Object? data, String? retryAfter) {
        final options = RequestOptions(path: '/login');
        return DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<Object?>(
            requestOptions: options,
            statusCode: 429,
            data: data,
            headers: Headers.fromMap({
              if (retryAfter != null) 'retry-after': [retryAfter],
            }),
          ),
        );
      }

      final headerOnly = mapDioError(
        dioError({'code': 'too_many_attempts', 'message': 'x'}, '45'),
      );
      expect(headerOnly, isA<TooManyRequestsException>());
      expect((headerOnly as ServerException).errorModel.retryAfterSeconds, 45);

      final bodyWins = mapDioError(
        dioError({'message': 'x', 'retry_after_seconds': 30}, '45'),
      );
      expect((bodyWins as ServerException).errorModel.retryAfterSeconds, 30);

      final neither = mapDioError(dioError({'message': 'x'}, null));
      expect((neither as ServerException).errorModel.retryAfterSeconds, isNull);
    });

    test('failure keeps the Arabic message and the seconds', () {
      final failure = mapLoginExceptionToFailure(
        TooManyRequestsException(
          const ErrorModel(
            statusCode: 429,
            message: _rateLimitMessage,
            code: 'too_many_attempts',
            retryAfterSeconds: 3,
          ),
        ),
      );
      // The app re-words the wait itself (correct Arabic plural
      // for the real seconds); the seconds ride along unchanged.
      expect(failure.message, ErrorMessages.tooManyRequestsAfter(3));
      expect(failure.retryAfterSeconds, 3);

      // English backend text never reaches the Arabic UI, but
      // the wait still does.
      final english = mapExceptionToFailure(
        TooManyRequestsException(
          const ErrorModel(
            statusCode: 429,
            message: 'Too many attempts.',
            code: 'too_many_attempts',
            retryAfterSeconds: 9,
          ),
        ),
      );
      expect(english.message, ErrorMessages.tooManyRequestsAfter(9));
      expect(english.retryAfterSeconds, 9);
    });
  });

  testWidgets('login 429: grey disabled button counts down live, '
      're-enables at zero, no early retry', (tester) async {
    final repo = _FakeAuthRepository()
      ..loginFailure = const ServerFailure(
        _rateLimitMessage,
        retryAfterSeconds: 3,
      );
    final cubit = AuthCubit(
      RestoreSessionUseCase(repo),
      LoginUseCase(repo),
      LogoutUseCase(repo),
    );
    addTearDown(cubit.close);
    await cubit.appStarted();

    await tester.pumpWidget(
      _host(
        BlocProvider<AuthCubit>.value(value: cubit, child: const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '777555444');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret-123');
    await tester.pump();
    // Title and button share the text; tap the button itself.
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    await tester.pump();

    // Duration told (banner) + live countdown on the button.
    expect(find.text(_rateLimitMessage), findsOneWidget);
    expect(find.text('حاول بعد 3 ثانية'), findsOneWidget);
    expect(_submitButton(tester, 'حاول بعد 3 ثانية').onPressed, isNull);
    expect(repo.loginCalls, 1);

    // Tapping while blocked sends nothing.
    await tester.tap(find.text('حاول بعد 3 ثانية'));
    await tester.pump();
    expect(repo.loginCalls, 1);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('حاول بعد 2 ثانية'), findsOneWidget);
    expect(_submitButton(tester, 'حاول بعد 2 ثانية').onPressed, isNull);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('حاول بعد 1 ثانية'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    // Zero: label back, button enabled, stale banner cleared.
    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(_submitButton(tester, 'تسجيل الدخول').onPressed, isNotNull);
    expect(find.text(_rateLimitMessage), findsNothing);
  });

  testWidgets(
    'forgot-password 429: send button counts down, re-enables at zero',
    (tester) async {
      final repo = _FakeAuthRepository()
        ..forgotFailure = const ServerFailure(
          _rateLimitMessage,
          retryAfterSeconds: 2,
        );
      await tester.pumpWidget(_host(ForgotPasswordScreen(repository: repo)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '777555444');
      await tester.pump();
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pump();
      await tester.pump();

      expect(find.text(_rateLimitMessage), findsOneWidget);
      expect(find.text('حاول بعد 2 ثانية'), findsOneWidget);
      expect(_submitButton(tester, 'حاول بعد 2 ثانية').onPressed, isNull);
      expect(repo.forgotCalls, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('حاول بعد 1 ثانية'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('إرسال رمز التحقق'), findsOneWidget);
      expect(_submitButton(tester, 'إرسال رمز التحقق').onPressed, isNotNull);
      expect(find.text(_rateLimitMessage), findsNothing);
    },
  );
}
