import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';

/// One shipment assigned to a trip, as embedded by the backend's
/// `TripResource` when the shipments relation is loaded (trip
/// detail): `{id, tracking_number, status, total_weight}`.
class TripShipment extends Equatable {
  const TripShipment({
    required this.id,
    required this.trackingNumber,
    required this.totalWeight,
    this.status,
  });

  final int id;
  final String trackingNumber;

  /// Null until the shipment is actually weighed — never shown
  /// as 0 kg.
  final double? totalWeight;
  final ShipmentStatus? status;

  String get weightText => _weightText(totalWeight);

  factory TripShipment.fromJson(Map<String, dynamic> json) => TripShipment(
    id: (json['id'] as num?)?.toInt() ?? 0,
    trackingNumber: json['tracking_number']?.toString() ?? '',
    totalWeight: (json['total_weight'] as num?)?.toDouble(),
    status: ShipmentStatus.fromValue(json['status']),
  );

  @override
  List<Object?> get props => [id, trackingNumber, totalWeight, status];
}

/// One of the signed-in driver's trips, mirroring the backend's
/// `TripResource` (GET /driver/trips, GET /driver/trips/{id}).
///
/// Branch *names* are not part of the resource — the trip carries
/// branch ids, and the presentation layer resolves names through
/// the public reference data ([BranchRef]); until then the route
/// falls back to plain Arabic («لم يحدد الفرع بعد» /
/// «اسم الفرع غير متاح») — never a raw id.
class DriverTrip extends Equatable {
  const DriverTrip({
    required this.id,
    required this.tripNumber,
    required this.sourceBranchId,
    required this.destinationBranchId,
    required this.driverUserId,
    required this.status,
    required this.shipmentsCount,
    required this.totalWeight,
    this.vehicleId,
    this.departedAt,
    this.arrivedAt,
    this.notes,
    this.shipments,
    this.createdAt,
    this.updatedAt,
  });

  final int id;

  /// Server-generated number, e.g. `TRP-000123`.
  final String tripNumber;
  final int sourceBranchId;
  final int destinationBranchId;
  final int driverUserId;
  final TripStatus status;

  /// Computed on the server from the assigned shipments.
  final int shipmentsCount;

  /// Null until the trip's shipments are actually weighed —
  /// never shown as 0 kg.
  final double? totalWeight;

  final int? vehicleId;
  final DateTime? departedAt;
  final DateTime? arrivedAt;
  final String? notes;

  /// Assigned-shipment summaries — only present on the detail
  /// response; `null` on list items.
  final List<TripShipment>? shipments;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  DriverTrip copyWith({
    TripStatus? status,
    DateTime? departedAt,
    DateTime? arrivedAt,
    List<TripShipment>? shipments,
  }) => DriverTrip(
    id: id,
    tripNumber: tripNumber,
    sourceBranchId: sourceBranchId,
    destinationBranchId: destinationBranchId,
    driverUserId: driverUserId,
    status: status ?? this.status,
    shipmentsCount: shipmentsCount,
    totalWeight: totalWeight,
    vehicleId: vehicleId,
    departedAt: departedAt ?? this.departedAt,
    arrivedAt: arrivedAt ?? this.arrivedAt,
    notes: notes,
    shipments: shipments ?? this.shipments,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  String get displayCode => tripNumber;

  String get shipmentsText => '$shipmentsCount شحنة';

  String get weightText => _weightText(totalWeight);

  bool get isScheduled => status == TripStatus.scheduled;
  bool get isInProgress => status == TripStatus.inProgress;
  bool get isCompleted => status == TripStatus.completed;

  factory DriverTrip.fromJson(Map<String, dynamic> json) {
    final rawShipments = json['shipments'];
    return DriverTrip(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tripNumber: json['trip_number']?.toString() ?? '',
      sourceBranchId: (json['source_branch_id'] as num?)?.toInt() ?? 0,
      destinationBranchId:
          (json['destination_branch_id'] as num?)?.toInt() ?? 0,
      driverUserId: (json['driver_user_id'] as num?)?.toInt() ?? 0,
      status: TripStatus.fromValue(json['status']) ?? TripStatus.scheduled,
      shipmentsCount: (json['shipments_count'] as num?)?.toInt() ?? 0,
      totalWeight: (json['total_weight'] as num?)?.toDouble(),
      vehicleId: (json['vehicle_id'] as num?)?.toInt(),
      departedAt: DateTime.tryParse(json['departed_at']?.toString() ?? ''),
      arrivedAt: DateTime.tryParse(json['arrived_at']?.toString() ?? ''),
      notes: json['notes']?.toString(),
      shipments: rawShipments is List
          ? rawShipments
                .whereType<Map>()
                .map((e) => TripShipment.fromJson(
                      Map<String, dynamic>.from(e),
                    ))
                .toList()
          : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => [
    id,
    tripNumber,
    sourceBranchId,
    destinationBranchId,
    driverUserId,
    status,
    shipmentsCount,
    totalWeight,
    vehicleId,
    departedAt,
    arrivedAt,
    notes,
    shipments,
    createdAt,
    updatedAt,
  ];
}

/// What POST /trips/{id}/depart returns: the started trip plus the
/// ONE trip OTP (6 digits). The OTP is deliberately not part of
/// `TripResource` — it only ever arrives in the depart response
/// (and in the driver's depart notification), and the driver shows
/// this same code at the source handover AND at the destination
/// receipt (POST /trips/{id}/arrive {code}).
class DepartResult extends Equatable {
  const DepartResult({required this.trip, required this.otpCode});

  final DriverTrip trip;

  /// 6-digit trip OTP, e.g. `482916`.
  final String otpCode;

  factory DepartResult.fromJson(Map<String, dynamic> json) {
    final tripJson = json['trip'];
    final otp = json['otp_code']?.toString() ?? '';
    if (tripJson is! Map || otp.isEmpty) {
      throw ServerException(
        const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
      );
    }
    return DepartResult(
      trip: DriverTrip.fromJson(Map<String, dynamic>.from(tripJson)),
      otpCode: otp,
    );
  }

  @override
  List<Object?> get props => [trip, otpCode];
}

/// «لم يوزن بعد» while the real weight is unknown; otherwise the
/// real weight with its unit. A missing weight is never 0 kg.
String _weightText(double? value) =>
    value == null ? 'لم يوزن بعد' : '${_formatWeight(value)} كجم';

/// `850` for whole numbers, `6.8` otherwise — the designs write
/// weights both ways.
String _formatWeight(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}
