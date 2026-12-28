import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/features/home/domain/entities/driver_trip.dart';

Map<String, dynamic> base() => {
  'id': 9,
  'trip_number': 'TRP-000009',
  'source_branch_id': 1,
  'destination_branch_id': 2,
  'driver_user_id': 3,
  'status': 'scheduled',
  'vehicle_id': 1,
  'vehicle_plate': '12345-أ',
  'vehicle_model': 'دينا',
  'vehicle_capacity_kg': '1000',
};

void main() {
  test('rows carry count and per-shipment weights when count missing', () {
    final trip = DriverTrip.fromJson({
      ...base(),
      'shipments': [
        {'id': 1, 'tracking_number': 'A', 'status': 'at_source_branch', 'total_weight': '2.50', 'parcels_count': 1},
        {'id': 2, 'tracking_number': 'B', 'status': 'at_source_branch', 'total_weight': null, 'parcels_count': 2},
      ],
    });
    expect(trip.shipmentsCount, 2);
    expect(trip.shipmentsText, 'شحنتان');
    expect(trip.shipments!.first.weightText, contains('2.5'));
    expect(trip.shipments!.last.weightText, 'لم يوزن بعد');
    // One unweighed shipment: total stays unknown, never 0/partial.
    expect(trip.totalWeight, isNull);
    expect(trip.weightText, 'لم يوزن بعد');
  });

  test('missing count and rows is unknown, never fabricated zero', () {
    final trip = DriverTrip.fromJson(base());
    expect(trip.shipmentsCount, isNull);
    expect(trip.shipmentsText, 'غير معروف');
    expect(trip.weightText, isNot(contains('0')));
  });

  test('vehicle number is the entered plate, never the database id', () {
    final trip = DriverTrip.fromJson({...base(), 'shipments_count': 0, 'total_weight': 0});
    expect(trip.vehiclePlate, '12345-أ');
    expect(trip.vehiclePlate, isNot('1'));
    expect(trip.shipmentsText, 'لا شحنات');
  });
}
