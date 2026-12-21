import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/features/home/home.dart';

import 'fakes.dart';

void main() {
  group('null total_weight (not weighed yet)', () {
    test('trip weight stays null and reads «لم يوزن بعد», never 0 كجم', () {
      final json = tripJson(id: 1, number: 'TRP-1', status: 'scheduled')
        ..['total_weight'] = null;
      final trip = DriverTrip.fromJson(json);
      expect(trip.totalWeight, isNull);
      expect(trip.weightText, 'لم يوزن بعد');
    });

    test('missing total_weight also reads «لم يوزن بعد»', () {
      final json = tripJson(id: 2, number: 'TRP-2', status: 'scheduled')
        ..remove('total_weight');
      expect(DriverTrip.fromJson(json).weightText, 'لم يوزن بعد');
    });

    test('real trip weight shows with كجم', () {
      final trip = DriverTrip.fromJson(
        tripJson(id: 3, number: 'TRP-3', status: 'scheduled'),
      );
      expect(trip.totalWeight, 6.8);
      expect(trip.weightText, '6.8 كجم');
    });

    test('shipment weight null reads «لم يوزن بعد»; real shows كجم', () {
      final unweighed = TripShipment.fromJson({
        'id': 10,
        'tracking_number': 'YB-1',
        'status': 'at_source_branch',
        'total_weight': null,
      });
      expect(unweighed.totalWeight, isNull);
      expect(unweighed.weightText, 'لم يوزن بعد');

      final weighed = TripShipment.fromJson({
        'id': 11,
        'tracking_number': 'YB-2',
        'status': 'at_source_branch',
        'total_weight': 2.0,
      });
      expect(weighed.weightText, '2 كجم');
    });
  });

  group('missing/unknown trip branch', () {
    test('null source/destination branch never shows فرع #0', () {
      final json = tripJson(id: 4, number: 'TRP-4', status: 'scheduled')
        ..['source_branch_id'] = null
        ..['destination_branch_id'] = null;
      final trip = DriverTrip.fromJson(json);
      final branches = BranchDirectory.fromList(kBranches);
      expect(branches.nameOf(trip.sourceBranchId), 'لم يحدد الفرع بعد');
      expect(branches.nameOf(trip.destinationBranchId), 'لم يحدد الفرع بعد');
    });

    test('unknown branch id shows plain Arabic, not the raw id', () {
      expect(BranchDirectory.empty.nameOf(99), 'اسم الفرع غير متاح');
      expect(BranchDirectory.fromList(kBranches).nameOf(1), 'صنعاء');
    });
  });
}
