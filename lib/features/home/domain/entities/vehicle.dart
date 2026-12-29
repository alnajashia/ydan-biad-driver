import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/formatters.dart';

/// One entry of the vehicle-type catalog (GET /reference →
/// `vehicle_types: [{code, name_ar, ...}]`): [code] is what
/// POST /driver/vehicles sends as `type`, [label] is shown.
class VehicleTypeOption extends Equatable {
  const VehicleTypeOption({required this.code, required this.label});

  final String code;
  final String label;

  /// Bundled catalog, used until /reference answers (and if it
  /// carries no types): the seeded backend codes.
  static const List<VehicleTypeOption> fallback = [
    VehicleTypeOption(code: 'truck', label: 'شاحنة'),
    VehicleTypeOption(code: 'hilux', label: 'هيلوكس'),
    VehicleTypeOption(code: 'van', label: 'فان'),
    VehicleTypeOption(code: 'pickup', label: 'بيك أب'),
    VehicleTypeOption(code: 'motorcycle', label: 'دراجة نارية'),
  ];

  @override
  List<Object?> get props => [code, label];
}

/// One of the driver's own vehicles, mirroring the backend's
/// `VehicleResource` (GET /driver/vehicles → `{vehicles: [...]}`).
///
/// The driver may add many vehicles and any number may be تعمل
/// at once; after adding, only [maxLoadKg] and [status] may
/// change — plate number, type, model and year are read-only.
class Vehicle extends Equatable {
  const Vehicle({
    required this.id,
    required this.model,
    required this.plateNumber,
    required this.maxLoadKg,
    this.type,
    this.typeCode,
    this.typeLabel,
    this.year,
    this.status,
  });

  final int id;

  /// Free-text model name from the backend, e.g. `Toyota Hilux`.
  final String model;
  final String plateNumber;

  /// Maximum load in kilograms (الحمولة القصوى). Null when the
  /// backend did not specify it — never a fabricated 0.
  final double? maxLoadKg;

  final VehicleType? type;

  /// Raw catalog code (`hilux`, `truck`, or an admin-added code
  /// the bundled enum does not know).
  final String? typeCode;

  /// Server label for the type (`type_label`), e.g. «هيلوكس».
  final String? typeLabel;

  /// Year of manufacture (سنة الصنع), when recorded.
  final int? year;

  /// تعمل / لا تعمل — exactly two states.
  final VehicleStatus? status;

  bool get isWorking => status?.isWorking ?? false;

  String get name => model.trim().isEmpty ? 'مركبة' : model.trim();

  /// The type as shown: server label first, then the bundled
  /// enum label; an unknown code is never shown raw.
  String? get displayTypeLabel {
    final label = typeLabel?.trim();
    if (label != null && label.isNotEmpty) return label;
    return type?.label;
  }

  String get capacityText {
    final load = maxLoadKg;
    if (load == null || load <= 0) return 'غير محددة';
    return 'حمولة ${Formatters.weightKg(load)}';
  }

  /// Details line for the vehicle card: type • plate • year.
  /// Empty parts are omitted, never shown dangling.
  String get detailsText {
    final parts = <String>[
      ?displayTypeLabel,
      if (plateNumber.trim().isNotEmpty) 'لوحة ${plateNumber.trim()}',
      if (year != null) '$year',
    ];
    return parts.join(' • ');
  }

  Vehicle copyWith({double? maxLoadKg, VehicleStatus? status}) => Vehicle(
    id: id,
    model: model,
    plateNumber: plateNumber,
    maxLoadKg: maxLoadKg ?? this.maxLoadKg,
    type: type,
    typeCode: typeCode,
    typeLabel: typeLabel,
    year: year,
    status: status ?? this.status,
  );

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final code = json['type']?.toString().trim();
    return Vehicle(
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
      type: VehicleType.fromValue(code),
      typeCode: (code == null || code.isEmpty) ? null : code,
      typeLabel: json['type_label']?.toString().trim(),
      year: Formatters.integer(json['year']),
      status: VehicleStatus.fromValue(json['status']),
    );
  }

  @override
  List<Object?> get props => [
    id,
    model,
    plateNumber,
    maxLoadKg,
    type,
    typeCode,
    typeLabel,
    year,
    status,
  ];
}
