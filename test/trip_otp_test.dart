import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/constants/app_enums.dart';
import 'package:ydan_biad_driver/features/home/home.dart';
import 'package:ydan_biad_driver/features/notifications/notifications.dart';

import 'fakes.dart';

/// The ONE trip code the driver shows both warehouse keepers:
/// read back from secure storage when an older build stored it,
/// and out of the trip notification body. There is no driver
/// depart/arrive any more — the keepers' handovers start and
/// complete the trip (Ahmed, 2026-12-29).
void main() {
  group('TripOtpStore.normalize', () {
    test('keeps a 6-digit code, rejects anything else', () {
      expect(TripOtpStore.normalize('482916'), '482916');
      expect(TripOtpStore.normalize('48291'), isNull);
      expect(TripOtpStore.normalize('4829167'), isNull);
      expect(TripOtpStore.normalize('abcdef'), isNull);
      expect(TripOtpStore.normalize(null), isNull);
      expect(TripOtpStore.normalize('رمز 482916'), '482916');
    });
  });

  group('AppNotification.tripOtp', () {
    test('reads the code out of the depart notification body', () {
      const n = AppNotification(
        id: 1,
        title: 'بدأت الرحلة TRP-000105',
        body:
            'رمز الرحلة: 482916. أظهر هذا الرمز عند استلام الشحنات من فرع الإرسال وعند تسليمها في فرع التسليم.',
        isRead: false,
      );
      expect(n.tripOtp, '482916');
    });

    test('is null for notifications without a trip code', () {
      const n = AppNotification(
        id: 2,
        title: 'تنبيه صيانة',
        body: 'موعد صيانة المركبة اقترب',
        isRead: false,
      );
      expect(n.tripOtp, isNull);
    });
  });

  group('ShipmentStatus (Ahmed’s status list)', () {
    test('to_source_branch maps to في طريقها إلى فرع الإرسال', () {
      expect(
        ShipmentStatus.fromValue('to_source_branch'),
        ShipmentStatus.toSourceBranch,
      );
      expect(ShipmentStatus.toSourceBranch.label, 'في طريقها إلى فرع الإرسال');
    });

    test('exception statuses carry Ahmed’s labels', () {
      expect(ShipmentStatus.cancelled.label, 'ملغاة');
      expect(ShipmentStatus.onHold.label, 'معلقة');
    });
  });

  group('TripsLoaded.orderedTasks', () {
    test('active trips first, then the finished history', () {
      final loaded = TripsLoaded(
        trips: [
          tripFromJson(tripJson(id: 3, number: 'TRP-3', status: 'completed')),
          tripFromJson(tripJson(id: 1, number: 'TRP-1', status: 'scheduled')),
          tripFromJson(tripJson(id: 4, number: 'TRP-4', status: 'cancelled')),
          tripFromJson(tripJson(id: 2, number: 'TRP-2', status: 'in_progress')),
        ],
        branches: BranchDirectory.fromList(kBranches),
      );
      expect(loaded.orderedTasks.map((t) => t.tripNumber).toList(), [
        'TRP-2',
        'TRP-1',
        'TRP-3',
        'TRP-4',
      ]);
    });
  });
}
