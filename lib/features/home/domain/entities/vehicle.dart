import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/formatters.dart';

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

  /// Maximum load in kilograms (the «الحمولة القصوى»). Null when
  /// the backend did not specify it — never a fabricated 0.
  final double? maxLoadKg;

  final VehicleType? type;
  final VehicleStatus? status;

  String get name => model.trim().isEmpty ? 'مركبة' : model.trim();

  String get capacityText {
    final load = maxLoadKg;
    if (load == null || load <= 0) return 'غير محددة';
    return 'حمولة ${Formatters.weightKg(load)}';
  }

  /// Details line for the vehicle card: type • plate. An empty
  /// plate is omitted, never shown as «لوحة » with nothing after it.
  String get detailsText {
    final parts = <String>[
      if (type != null) type!.label,
      if (plateNumber.trim().isNotEmpty) 'لوحة ${plateNumber.trim()}',
    ];
    return parts.join(' • ');
  }

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: Formatters.integer(json['id']) ?? 0,
    // Defensive: model/plate may arrive under alias keys or as
    // non-strings; capacity is a decimal column and may be a
    // string ("1200.00") under either capacity key.
    model: (json['model'] ?? json['name'] ?? '').toString().trim(),
    plateNumber: (json['plate_number'] ?? json['plate'] ?? '')
        .toString()
        .trim(),
    maxLoadKg: Formatters.positiveWeight(
      json['max_load_kg'] ?? json['capacity_kg'] ?? json['capacity'],
    ),
    type: VehicleType.fromValue(json['type']?.toString()),
    status: VehicleStatus.fromValue(json['status']?.toString()),
  );

  @override
  List<Object?> get props => [id, model, plateNumber, maxLoadKg, type, status];
}
