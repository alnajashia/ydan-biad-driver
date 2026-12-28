import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';

/// One shipment assigned to a trip, as embedded by the backend's
/// `TripResource` / `BranchTransferTripResource`:
/// `{id, tracking_number, status, total_weight}`.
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

/// Which backend entity a [DriverTrip] came from. The two live in
/// separate tables, so their ids can collide — every detail/action
/// call must carry the kind alongside the id.
enum TripKind {
  /// Intercity driver trip (`GET /driver/trips`): warehouse keeper
  /// at both ends, one trip OTP shown at pickup and at receipt.
  intercity,

  /// Flexible branch-to-branch transfer trip assigned to this
  /// driver (`GET /driver/transfer-trips`, Ahmed 2026-12-28):
  /// 1..n shipments, same-city allowed, vehicle optional. Pickup
  /// is from the source branch's warehouse keeper; the transfer
  /// code is given to the destination branch's warehouse keeper,
  /// who confirms receipt — the driver never completes it himself.
  branchTransfer,
}

/// One of the signed-in driver's trips: an intercity trip
/// (`TripResource`) or a branch-to-branch transfer trip
/// (`BranchTransferTripResource`).
///
/// Branch names resolve through the public reference data
/// ([BranchRef]); a transfer trip also carries its branch names,
/// used as the fallback — never a raw id.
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
    this.kind = TripKind.intercity,
    this.transferCode,
    this.sourceBranchName,
    this.destinationBranchName,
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

  final TripKind kind;

  /// Transfer trips only: the code the driver gives the
  /// destination branch's warehouse keeper. It is issued when the
  /// source keeper hands the batch over, exposed to the assignee
  /// only while the trip is «قيد الإنجاز», and consumed when the
  /// destination keeper confirms receipt.
  final String? transferCode;

  /// Branch names as carried by the resource, when present.
  final String? sourceBranchName;
  final String? destinationBranchName;

  final int? vehicleId;
  final DateTime? departedAt;
  final DateTime? arrivedAt;
  final String? notes;

  /// Assigned-shipment summaries — present on the detail response
  /// (and on transfer-trip list items); `null` when not loaded.
  final List<TripShipment>? shipments;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isTransfer => kind == TripKind.branchTransfer;

  DriverTrip copyWith({
    TripStatus? status,
    DateTime? departedAt,
    DateTime? arrivedAt,
    List<TripShipment>? shipments,
    String? transferCode,
  }) => DriverTrip(
    id: id,
    tripNumber: tripNumber,
    sourceBranchId: sourceBranchId,
    destinationBranchId: destinationBranchId,
    driverUserId: driverUserId,
    status: status ?? this.status,
    shipmentsCount: shipmentsCount,
    totalWeight: totalWeight,
    kind: kind,
    transferCode: transferCode ?? this.transferCode,
    sourceBranchName: sourceBranchName,
    destinationBranchName: destinationBranchName,
    vehicleId: vehicleId,
    departedAt: departedAt ?? this.departedAt,
    arrivedAt: arrivedAt ?? this.arrivedAt,
    notes: notes,
    shipments: shipments ?? this.shipments,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  String get displayCode => tripNumber;

  /// «شحنة واحدة» / «شحنتان» / «3 شحنة» — a one-shipment transfer
  /// trip reads naturally, never «1 شحنة».
  String get shipmentsText => switch (shipmentsCount) {
    1 => 'شحنة واحدة',
    2 => 'شحنتان',
    _ => '$shipmentsCount شحنة',
  };

  String get weightText => _weightText(totalWeight);

  bool get isScheduled => status == TripStatus.scheduled;
  bool get isInProgress => status == TripStatus.inProgress;
  bool get isCompleted => status == TripStatus.completed;

  factory DriverTrip.fromJson(Map<String, dynamic> json) {
    final rawShipments = json['shipments'];
    final shipments = rawShipments is List
        ? rawShipments
              .whereType<Map>()
              .map((e) => TripShipment.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : null;
    final isTransfer =
        json['kind'] == 'branch_transfer_trip' ||
        json['task_kind'] == 'branch_transfer_trip' ||
        json.containsKey('assignee_type');
    return DriverTrip(
      id: (json['id'] as num?)?.toInt() ?? 0,
      tripNumber: json['trip_number']?.toString() ?? '',
      sourceBranchId: (json['source_branch_id'] as num?)?.toInt() ?? 0,
      destinationBranchId:
          (json['destination_branch_id'] as num?)?.toInt() ?? 0,
      driverUserId: (json['driver_user_id'] as num?)?.toInt() ?? 0,
      status: TripStatus.fromValue(json['status']) ?? TripStatus.scheduled,
      shipmentsCount:
          (json['shipments_count'] as num?)?.toInt() ?? shipments?.length ?? 0,
      // Transfer trips carry no trip-level weight: sum the real
      // shipment weights, and stay «لم يوزن بعد» while any of them
      // is still unweighed — never a partial or invented total.
      totalWeight:
          (json['total_weight'] as num?)?.toDouble() ?? _sumWeights(shipments),
      kind: isTransfer ? TripKind.branchTransfer : TripKind.intercity,
      transferCode: json['transfer_code']?.toString(),
      sourceBranchName: _branchName(
        json['source_branch'],
        json['source_branch_name'],
      ),
      destinationBranchName: _branchName(
        json['destination_branch'],
        json['destination_branch_name'],
      ),
      vehicleId: (json['vehicle_id'] as num?)?.toInt(),
      departedAt: DateTime.tryParse(
        (json['departed_at'] ?? json['started_at'])?.toString() ?? '',
      ),
      arrivedAt: DateTime.tryParse(
        (json['arrived_at'] ?? json['completed_at'])?.toString() ?? '',
      ),
      notes: json['notes']?.toString(),
      shipments: shipments,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  static String? _branchName(Object? branch, Object? flatName) {
    if (branch is Map) {
      final name = branch['name']?.toString();
      if (name != null && name.isNotEmpty) return name;
    }
    final name = flatName?.toString();
    return (name == null || name.isEmpty) ? null : name;
  }

  static double? _sumWeights(List<TripShipment>? shipments) {
    if (shipments == null || shipments.isEmpty) return null;
    var total = 0.0;
    for (final shipment in shipments) {
      final weight = shipment.totalWeight;
      if (weight == null) return null;
      total += weight;
    }
    return total;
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
    kind,
    transferCode,
    sourceBranchName,
    destinationBranchName,
    vehicleId,
    departedAt,
    arrivedAt,
    notes,
    shipments,
    createdAt,
    updatedAt,
  ];
}

/// What starting a trip returns: the started trip plus its ONE
/// code. Intercity: POST /trips/{id}/depart → `otp_code`, shown
/// to the warehouse keeper at the source pickup AND again to the
/// destination keeper at receipt. Transfer: POST
/// /driver/transfer-trips/{id}/start → the trip carries
/// `transfer_code`, given to the destination branch's warehouse
/// keeper, who confirms receipt.
class DepartResult extends Equatable {
  const DepartResult({required this.trip, required this.otpCode});

  final DriverTrip trip;

  /// The trip code, e.g. `482916`.
  final String otpCode;

  factory DepartResult.fromJson(Map<String, dynamic> json) {
    final tripJson = json['trip'] ?? json['transfer_trip'];
    if (tripJson is! Map) {
      throw ServerException(
        const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
      );
    }
    final trip = DriverTrip.fromJson(Map<String, dynamic>.from(tripJson));
    final otp = json['otp_code']?.toString() ?? trip.transferCode ?? '';
    if (otp.isEmpty) {
      throw ServerException(
        const ErrorModel(statusCode: 0, message: 'حدث خطأ، حاول مجدداً.'),
      );
    }
    return DepartResult(trip: trip, otpCode: otp);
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
