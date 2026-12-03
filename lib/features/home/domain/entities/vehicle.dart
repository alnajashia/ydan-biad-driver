import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

/// One of the driver's vehicles, mirroring the backend's
/// `VehicleResource` (GET /driver/vehicle → `{vehicles: [...]}`).
class Vehicle extends Equatable {
  const Vehicle({
    required this.id,
    required this.model,
    required this.plateNumber,
    required this.maxLoadKg,
    this.type,
    this.status,
  });

  final int id;

  /// Free-text model name from the backend, e.g. `Toyota Hiace`.
  final String model;
  final String plateNumber;

  /// Maximum load in kilograms (the «الحمولة القصوى»).
  final double maxLoadKg;

  final VehicleType? type;
  final VehicleStatus? status;

  String get name => model;

  String get capacityText {
    final load = maxLoadKg == maxLoadKg.roundToDouble()
        ? maxLoadKg.toInt().toString()
        : maxLoadKg.toStringAsFixed(1);
    return 'حمولة $load كجم';
  }

  /// Details line for the vehicle card: type • plate.
  String get detailsText {
    final parts = <String>[
      if (type != null) type!.label,
      'لوحة $plateNumber',
    ];
    return parts.join(' • ');
  }

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: (json['id'] as num?)?.toInt() ?? 0,
    model: json['model']?.toString() ?? '',
    plateNumber: json['plate_number']?.toString() ?? '',
    maxLoadKg: (json['max_load_kg'] as num?)?.toDouble() ?? 0,
    type: VehicleType.fromValue(json['type']),
    status: VehicleStatus.fromValue(json['status']),
  );

  @override
  List<Object?> get props => [id, model, plateNumber, maxLoadKg, type, status];
}
