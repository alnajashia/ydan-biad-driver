import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/utils/formatters.dart';
import 'package:ydan_biad_driver/features/home/home.dart';

import 'fakes.dart';

/// Driver weight audit (Ahmed, 2026-12-28): decimal strings,
/// zero/partial «لم يوزن بعد», 2dp, parcels, vehicle capacity,
/// transfer totals, done/cancelled weight+count.
void main() {
  group('1+3 decimal-string parse and 2dp formatting', () {
    test('string total_weight parses instead of crashing', () {
      final json = tripJson(id: 1, number: 'TRP-1', status: 'scheduled')
        ..['total_weight'] = '6.85'
        ..['shipments_count'] = '3';
      final trip = DriverTrip.fromJson(json);
      expect(trip.totalWeight, 6.85);
      expect(trip.shipmentsCount, 3);
      expect(trip.weightText, '6.85 كجم');
    });

    test('2dp kept, trailing zeros trimmed, never 1dp rounding', () {
      expect(Formatters.weightText(6.85), '6.85 كجم');
      expect(Formatters.weightText(6.80), '6.8 كجم');
      expect(Formatters.weightText(2), '2 كجم');
      expect(Formatters.weightText(0.75), '0.75 كجم');
    });
  });

  group('2 zero/partial reads «لم يوزن بعد»', () {
    test('zero trip/shipment/parcel weight is not 0 كجم', () {
      final json = tripJson(id: 2, number: 'TRP-2', status: 'scheduled')
        ..['total_weight'] = 0;
      expect(DriverTrip.fromJson(json).weightText, 'لم يوزن بعد');
      final shipment = TripShipment.fromJson({
        'id': 1,
        'tracking_number': 'YB-1',
        'total_weight': '0.00',
      });
      expect(shipment.totalWeight, isNull);
      expect(shipment.weightText, 'لم يوزن بعد');
    });

    test('partial known_weight is never promoted to a total', () {
      final json = tripJson(id: 3, number: 'TRP-3', status: 'scheduled')
        ..['total_weight'] = null
        ..['known_weight'] = '3.50'
        ..['weighed_shipments_count'] = 1
        ..['unweighed_shipments_count'] = 2;
      final trip = DriverTrip.fromJson(json);
      expect(trip.totalWeight, isNull);
      expect(trip.weightText, 'لم يوزن بعد');
      expect(trip.knownWeight, 3.5);
    });

    test('unweighed count overrides a stale server total', () {
      final json = tripJson(id: 4, number: 'TRP-4', status: 'scheduled')
        ..['unweighed_shipments_count'] = 1;
      expect(DriverTrip.fromJson(json).totalWeight, isNull);
    });
  });

  group('4 parcel weights and count', () {
    test('parcels parse, count and per-parcel weights show', () {
      final shipment = TripShipment.fromJson({
        'id': 5,
        'tracking_number': 'YB-5',
        'status': 'at_source_branch',
        'total_weight': null,
        'parcels_count': '2',
        'parcels': [
          {'id': 1, 'weight': '1.25', 'item_count': 1},
          {'id': 2, 'weight': 0.75, 'item_count': 1},
        ],
      });
      expect(shipment.parcelsCount, 2);
      expect(shipment.parcelsText, 'طردان');
      // Every parcel weighed: the real sum is the shipment weight.
      expect(shipment.totalWeight, 2.0);
      expect(shipment.parcelWeightsText, 'أوزان الطرود: 1.25 كجم، 0.75 كجم');
    });

    test('one unweighed parcel keeps the shipment unweighed', () {
      final shipment = TripShipment.fromJson({
        'id': 6,
        'tracking_number': 'YB-6',
        'total_weight': null,
        'parcels': [
          {'id': 1, 'weight': '1.25'},
          {'id': 2, 'weight': null},
        ],
      });
      expect(shipment.totalWeight, isNull);
      expect(shipment.weightText, 'لم يوزن بعد');
      expect(shipment.parcelsText, 'طردان');
      expect(shipment.parcelWeightsText, 'أوزان الطرود: 1.25 كجم، لم يوزن بعد');
    });

    test('unknown parcel count is null, never fabricated 0', () {
      final shipment = TripShipment.fromJson({
        'id': 7,
        'tracking_number': 'YB-7',
        'total_weight': 1.5,
      });
      expect(shipment.parcelsCount, isNull);
      expect(shipment.parcelsText, isNull);
    });
  });

  group('5+6 vehicle capacity, plate and model', () {
    test('decimal-string capacity and alias keys parse', () {
      final vehicle = Vehicle.fromJson({
        'id': '11',
        'model': ' Toyota Hiace ',
        'plate_number': ' 12345 ',
        'max_load_kg': '1200.50',
        'type': 'van',
        'status': 'active',
      });
      expect(vehicle.id, 11);
      expect(vehicle.name, 'Toyota Hiace');
      expect(vehicle.detailsText, 'فان • لوحة 12345');
      expect(vehicle.maxLoadKg, 1200.5);
      expect(vehicle.capacityText, 'حمولة 1200.5 كجم');
    });

    test('missing/zero capacity is «غير محددة», never حمولة 0', () {
      for (final json in [
        {'id': 1, 'model': '', 'plate_number': ''},
        {'id': 1, 'model': 'Hilux', 'plate_number': '9', 'max_load_kg': 0},
        {'id': 1, 'model': 'Hilux', 'plate_number': '9', 'capacity_kg': '0'},
      ]) {
        final vehicle = Vehicle.fromJson(json);
        expect(vehicle.maxLoadKg, isNull);
        expect(vehicle.capacityText, 'غير محددة');
      }
      final bare = Vehicle.fromJson({'id': 1});
      expect(bare.name, 'مركبة');
      expect(bare.detailsText, '');
    });

    test('trip vehicle flat and nested shapes parse defensively', () {
      final flat = DriverTrip.fromJson(
        tripJson(id: 8, number: 'TRP-8', status: 'scheduled')
          ..['vehicle_plate'] = '777'
          ..['vehicle_model'] = 'Hiace'
          ..['vehicle_capacity_kg'] = '850.25',
      );
      expect(flat.vehiclePlate, '777');
      expect(flat.vehicleModel, 'Hiace');
      expect(flat.vehicleCapacityText, 'حمولة 850.25 كجم');

      final nested = DriverTrip.fromJson(
        tripJson(id: 9, number: 'TRP-9', status: 'scheduled')
          ..['vehicle_id'] = null
          ..['vehicle'] = {
            'id': '12',
            'plate_number': '888',
            'model': 'Hilux',
            'max_load_kg': '1000.00',
          },
      );
      expect(nested.vehiclePlate, isNot('12'));
      expect(nested.vehiclePlate, '888');
      expect(nested.vehicleCapacityKg, 1000);

      final none = DriverTrip.fromJson(
        tripJson(id: 10, number: 'TRP-10', status: 'scheduled')
          ..['vehicle_capacity_kg'] = 0,
      );
      expect(none.vehicleCapacityKg, isNull);
      expect(none.vehicleCapacityText, 'غير محددة');
    });
  });

  group('7 transfer total logic', () {
    test('complete transfer shipments sum (string weights)', () {
      final json = transferTripJson(
        id: 11,
        number: 'TRF-11',
        status: 'in_progress',
        shipmentsCount: 2,
      );
      json['shipments'] = [
        {'id': 1, 'tracking_number': 'YB-1', 'total_weight': '2.25'},
        {'id': 2, 'tracking_number': 'YB-2', 'total_weight': '0.75'},
      ];
      final trip = DriverTrip.fromJson(json);
      expect(trip.totalWeight, 3.0);
      expect(trip.weightText, '3 كجم');
    });

    test('partial transfer stays unweighed despite a server total', () {
      final json = transferTripJson(
        id: 12,
        number: 'TRF-12',
        status: 'in_progress',
        shipmentsCount: 2,
      );
      json['total_weight'] = '2.25';
      json['known_weight'] = '2.25';
      json['shipments'] = [
        {'id': 1, 'tracking_number': 'YB-1', 'total_weight': '2.25'},
        {'id': 2, 'tracking_number': 'YB-2', 'total_weight': null},
      ];
      final trip = DriverTrip.fromJson(json);
      expect(trip.totalWeight, isNull);
      expect(trip.weightText, 'لم يوزن بعد');
    });

    test('cancelled shipment neither adds nor blocks the total', () {
      final json = transferTripJson(
        id: 13,
        number: 'TRF-13',
        status: 'in_progress',
        shipmentsCount: 2,
      );
      json['shipments'] = [
        {
          'id': 1,
          'tracking_number': 'YB-1',
          'status': 'in_transit',
          'total_weight': '2.25',
        },
        {
          'id': 2,
          'tracking_number': 'YB-2',
          'status': 'cancelled',
          'total_weight': null,
        },
      ];
      expect(DriverTrip.fromJson(json).totalWeight, 2.25);
    });
  });

  group('8 done/cancelled weight and count', () {
    test('completed and cancelled trips keep real count and weight', () {
      final done = DriverTrip.fromJson(
        tripJson(id: 14, number: 'TRP-14', status: 'completed')
          ..['total_weight'] = '6.85',
      );
      expect(done.shipmentsText, '3 شحنات');
      expect(done.weightText, '6.85 كجم');

      final cancelled = DriverTrip.fromJson(
        tripJson(id: 15, number: 'TRP-15', status: 'cancelled')
          ..['total_weight'] = null
          ..['shipments_count'] = '1',
      );
      expect(cancelled.shipmentsText, 'شحنة واحدة');
      expect(cancelled.weightText, 'لم يوزن بعد');
    });
  });
}
