import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/errors/error_model.dart';
import 'package:ydan_biad_driver/core/network/paginated_response.dart';
import 'package:ydan_biad_driver/core/utils/app_validators.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/core/network/auth_session.dart';
import 'package:ydan_biad_driver/core/utils/formatters.dart';

void main() {
  group('AppValidators.yemeniPhone / normalize', () {
    test('accepts plain 9-digit number', () {
      expect(AppValidators.normalizeYemeniPhone('777123456'), '777123456');
      expect(AppValidators.yemeniPhone('777123456'), isNull);
    });
    test('normalizes +967 and leading 0', () {
      expect(AppValidators.normalizeYemeniPhone('+967777123456'), '777123456');
      expect(AppValidators.normalizeYemeniPhone('0777123456'), '777123456');
    });
    test('rejects wrong length / wrong prefix', () {
      expect(AppValidators.normalizeYemeniPhone('12345'), isNull);
      expect(AppValidators.normalizeYemeniPhone('677123456'), isNull);
      expect(AppValidators.yemeniPhone('123'), isNotNull);
    });
    test('phone error names the exact cause, never the country', () {
      expect(AppValidators.yemeniPhone('77783838'),
          'رقم الهاتف ناقص، يجب أن يكون 9 أرقام');
      expect(AppValidators.yemeniPhone('7771234567'),
          'رقم الهاتف أطول من 9 أرقام');
      expect(AppValidators.yemeniPhone('677123456'),
          'رقم الهاتف يجب أن يبدأ بـ 7');
      for (final bad in ['77783838', '7771234567', '677123456']) {
        expect(AppValidators.yemeniPhone(bad), isNot(contains('يمني')));
      }
    });
  });

  group('ErrorModel (Laravel payload)', () {
    test('parses message + field errors from a 422 body', () {
      final model = ErrorModel.fromResponse(422, {
        'message': 'The given data was invalid.',
        'errors': {
          'phone': ['The phone field is required.'],
        },
      });
      expect(model.statusCode, 422);
      expect(model.firstErrorFor('phone'), 'The phone field is required.');
      expect(model.hasFieldErrors, isTrue);
    });
  });

  group('PaginatedResponse (Laravel paginate)', () {
    test('parses items and page metadata', () {
      final page = PaginatedResponse.fromJson({
        'data': [
          {'id': 1},
          {'id': 2},
        ],
        'current_page': 1,
        'last_page': 3,
        'per_page': 2,
        'total': 5,
      }, (json) => json['id'] as int);
      expect(page.items, [1, 2]);
      expect(page.hasMore, isTrue);
      expect(page.total, 5);
    });
  });

  group('PaginatedResponse (Laravel resource collection with meta)', () {
    test('reads counters from meta', () {
      final page = PaginatedResponse.fromJson({
        'data': [
          {'id': 7},
        ],
        'meta': {
          'current_page': 2,
          'last_page': 4,
          'per_page': 15,
          'total': 50,
        },
      }, (json) => json['id'] as int);
      expect(page.items, [7]);
      expect(page.currentPage, 2);
      expect(page.hasMore, isTrue);
      expect(page.total, 50);
    });
  });

  group('AuthSession (flat backend login shape)', () {
    test('parses user + token pair + expiry', () {
      final session = AuthSession.fromJson({
        'user': {'id': 1, 'phone': '777123456'},
        'access_token': 'access',
        'refresh_token': 'refresh',
        'token_type': 'Bearer',
        'expires_in': 3600,
      });
      expect(session.isComplete, isTrue);
      expect(session.userJson['phone'], '777123456');
      expect(session.expiresInSeconds, 3600);
    });
  });

  group('Backend enums', () {
    test('values match the PHP enums exactly', () {
      expect(IdentityType.nationalId.value, 'national_id');
      expect(UserStatus.fromValue('suspended'), UserStatus.suspended);
      expect(Gender.fromValue('female'), Gender.female);
      expect(UserRole.fromValue('unknown'), isNull);
    });

    test('driver-era enums match the PHP enums (phases 1-4)', () {
      expect(UserRole.driver.value, 'driver');
      expect(UserRole.courier.value, 'courier');
      expect(TripStatus.inProgress.value, 'in_progress');
      expect(TripStatus.fromValue('scheduled'), TripStatus.scheduled);
      expect(
        ShipmentStatus.values.map((s) => s.value).toList(),
        [
          'awaiting_pickup',
          'to_source_branch',
          'at_source_branch',
          'in_transit',
          'at_destination_branch',
          'out_for_delivery',
          'delivered',
          'cancelled',
          'on_hold',
        ],
      );
      expect(
        ShipmentStatus.values.map((s) => s.label).toList(),
        [
          'عند المرسل',
          'في طريقها إلى فرع الإرسال',
          'في فرع الإرسال',
          'في الطريق إلى فرع التسليم',
          'في فرع التسليم',
          'في طريقها إلى المستلم',
          'تم التسليم',
          'ملغاة',
          'معلقة',
        ],
      );
      expect(VehicleType.motorcycle.value, 'motorcycle');
      // Exactly تعمل / لا تعمل; legacy maintenance reads لا تعمل.
      expect(VehicleStatus.fromValue('active'), VehicleStatus.active);
      expect(VehicleStatus.active.label, 'تعمل');
      expect(VehicleStatus.inactive.label, 'لا تعمل');
      expect(VehicleStatus.fromValue('maintenance'),
          VehicleStatus.inactive);
    });
  });

  group('Formatters', () {
    test('groups Yemeni phone digits', () {
      expect(Formatters.yemeniPhone('777123456'), '777 123 456');
    });
  });
}
