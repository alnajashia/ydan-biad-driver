import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/features/home/domain/entities/branch_directory.dart';
import 'package:ydan_biad_driver/features/home/domain/entities/driver_trip.dart';

Map<String, dynamic> base(Map<String, dynamic> extra) => {
  'id': 99,
  'source_branch_id': 1,
  'destination_branch_id': 2,
  'driver_user_id': 3,
  'status': 'in_progress',
  ...extra,
};

void main() {
  test('missing trip number never shows the database id', () {
    final trip = DriverTrip.fromJson(base({}));
    expect(trip.displayCode, 'رمز الرحلة غير متوفر بعد');
    expect(trip.displayCode, isNot(contains('99')));
  });

  test('partial known weight is labelled, never the total', () {
    final trip = DriverTrip.fromJson(
      base({
        'trip_number': 'TRP-1',
        'shipments_count': 2,
        'total_weight': null,
        'known_weight': '2.50',
        'weighed_shipments_count': 1,
        'unweighed_shipments_count': 1,
      }),
    );
    expect(trip.totalWeight, isNull);
    expect(trip.weightLabel, contains('لم يوزن بعد'));
    expect(trip.weightLabel, contains('المعروف حتى الآن'));
  });

  test('parcels_count 0 unknown; cancelled rows not carried', () {
    final shipment = TripShipment.fromJson({
      'id': 1,
      'tracking_number': 'YB-1',
      'total_weight': null,
      'parcels_count': 0,
    });
    expect(shipment.parcelsCount, isNull);
    expect(shipment.parcelsText, isNull);

    final trip = DriverTrip.fromJson(
      base({
        'trip_number': 'TRP-2',
        'shipments': [
          {
            'id': 1,
            'tracking_number': 'A',
            'status': 'cancelled',
            'total_weight': '5',
          },
          {
            'id': 2,
            'tracking_number': 'B',
            'status': 'in_transit',
            'total_weight': '2',
          },
        ],
      }),
    );
    expect(trip.shipmentsCount, 1);
    expect(trip.totalWeight, 2);
  });

  test('branch name fallback wins over missing branch id', () {
    expect(BranchDirectory.empty.nameOf(0, fallback: 'فرع تعز'), 'فرع تعز');
    expect(BranchDirectory.empty.nameOf(0), 'لم يحدد الفرع بعد');
  });
}
