import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/errors/error_messages.dart';
import 'package:ydan_biad_driver/core/errors/error_model.dart';
import 'package:ydan_biad_driver/core/errors/exceptions.dart';
import 'package:ydan_biad_driver/core/errors/failure_mapper.dart';

ValidationException _v(String field, String msg, {int? retry}) =>
    ValidationException(
      ErrorModel(
        statusCode: 422,
        message: msg,
        fieldErrors: {
          field: [msg],
        },
        retryAfterSeconds: retry,
      ),
    );

void main() {
  setUp(() => ErrorMessageLocale.languageCode = 'ar');

  test('known English state refusals become specific Arabic', () {
    expect(
      mapExceptionToFailure(
        _v('shipment_id', 'The shipment is already assigned to a trip.'),
      ).message,
      contains('مُسندة إلى رحلة مسبقاً'),
    );
    expect(
      mapExceptionToFailure(
        _v('status', 'This shipment is not awaiting pickup.'),
      ).message,
      contains('ليست عند المرسل'),
    );
    expect(
      mapExceptionToFailure(
        _v('status', 'Only a scheduled trip can depart.'),
      ).message,
      contains('ليست في حالة «لم تُنجز»'),
    );
    expect(
      mapExceptionToFailure(
        _v('code', 'Verification code is invalid or expired.'),
      ).message,
      contains('رمز التحقق غير صحيح أو انتهت صلاحيته'),
    );
    expect(
      mapExceptionToFailure(
        _v('phone', 'This phone number is already registered.'),
      ).message,
      contains('مسجل مسبقاً'),
    );
  });

  test('rate limit names the real wait from the payload', () {
    final model = ErrorModel.fromResponse(429, {
      'message': 'Too Many Attempts.',
      'retry_after_seconds': 900,
    });
    expect(model.retryAfterSeconds, 900);
    expect(
      mapExceptionToFailure(TooManyRequestsException(model)).message,
      contains('15 دقيقة'),
    );
  });

  test('code resend refusal names the real wait', () {
    expect(
      mapExceptionToFailure(
        _v('phone', 'Please wait before requesting a new code.', retry: 120),
      ).message,
      contains('دقيقتين'),
    );
  });

  test('known HTTP statuses get specific fallbacks, not generic', () {
    String msg(int code) => mapExceptionToFailure(
      ServerException(ErrorModel(statusCode: code, message: 'Server Error')),
    ).message;
    expect(msg(503), contains('متوقفة مؤقتاً'));
    expect(msg(413), contains('كبيرة جداً'));
    expect(msg(400), contains('حدّث الصفحة'));
    expect(msg(0), contains('اتصال آمن'));
  });

  test('blocked account on login is explicit', () {
    expect(
      mapLoginExceptionToFailure(
        ForbiddenException(
          const ErrorModel(statusCode: 423, message: 'This account is locked.'),
        ),
      ).message,
      contains('مقفل'),
    );
  });

  test('login wrong credentials stay one vague message', () {
    expect(
      mapLoginExceptionToFailure(
        _v('phone', 'The provided credentials are incorrect.'),
      ).message,
      'رقم الهاتف أو كلمة المرور غير صحيحة',
    );
  });
}
