import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/formatters.dart';

/// One parcel inside a [TripShipment] (`parcels[]` rows from the
/// backend: `{id, type_code, description, item_count, weight}`).
/// Its weight is null («لم يوزن بعد») until really weighed.
class TripParcel extends Equatable {
  const TripParcel({
    required this.id,
    required this.weight,
    this.description,
    this.itemCount,
  });

  final int id;
  final double? weight;
  final String? description;
  final int? itemCount;

  String get weightText => Formatters.weightText(weight);

  factory TripParcel.fromJson(Map<String, dynamic> json) => TripParcel(
    id: Formatters.integer(json['id']) ?? 0,
    // Decimal-string safe; zero/negative reads as not weighed.
    weight: Formatters.positiveWeight(json['weight']),
    description: json['description']?.toString(),
    itemCount: Formatters.integer(json['item_count']),
  );

  @override
  List<Object?> get props => [id, weight, description, itemCount];
}

/// One shipment assigned to a trip, as embedded by the backend's
/// `TripResource` / `BranchTransferTripResource`:
/// `{id, tracking_number, status, total_weight, parcels_count,
/// parcels}`.
class TripShipment extends Equatable {
  const TripShipment({
    required this.id,
    required this.trackingNumber,
    required this.totalWeight,
    this.status,
    this.parcels,
    this.parcelsCount,
    this.driverChecked = false,
    this.previousStatus,
    this.heldAt,
    this.holdReason,
  });

  final int id;
  final String trackingNumber;

  /// Null until the shipment is actually weighed — never shown
  /// as 0 kg. Derived from the parcel weights only when every
  /// parcel is really weighed and the server total is absent.
  final double? totalWeight;
  final ShipmentStatus? status;

  /// Parcel rows when the backend loaded them; null when absent.
  final List<TripParcel>? parcels;

  /// Real parcel count (`parcels_count`, else the loaded rows);
  /// null when unknown — never a fabricated 0.
  final int? parcelsCount;

  /// The driver already ticked this shipment off (server flag).
  final bool driverChecked;

  /// Hold record (`previous_status` / `held_at` / `hold_reason`)
  /// while the shipment itself is «معلقة»; null otherwise.
  final ShipmentStatus? previousStatus;
  final DateTime? heldAt;
  final String? holdReason;

  bool get isOnHold => status == ShipmentStatus.onHold;

  String get weightText => Formatters.weightText(totalWeight);

  /// «طرد واحد» / «طردان» / «3 طرود», or null when unknown.
  String? get parcelsText =>
      parcelsCount == null ? null : Formatters.parcels(parcelsCount!);

  /// Per-parcel weights for the row, e.g.
  /// «أوزان الطرود: 1.25 كجم، لم يوزن بعد»; null with no rows.
  String? get parcelWeightsText {
    final rows = parcels;
    if (rows == null || rows.isEmpty) return null;
    return 'أوزان الطرود: ${rows.map((e) => e.weightText).join('، ')}';
  }

  factory TripShipment.fromJson(Map<String, dynamic> json) {
    final rawParcels = json['parcels'];
    final parcels = rawParcels is List
        ? rawParcels
              .whereType<Map>()
              .map((e) => TripParcel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : null;
    final serverWeight = Formatters.positiveWeight(json['total_weight']);
    return TripShipment(
      id: Formatters.integer(json['id']) ?? 0,
      trackingNumber: json['tracking_number']?.toString() ?? '',
      totalWeight: serverWeight ?? _sumParcelWeights(parcels),
      status: ShipmentStatus.fromValue(json['status']?.toString()),
      parcels: parcels,
      // Zero is unknown, never a fabricated «0 طرد».
      parcelsCount:
          _positiveCount(json['parcels_count']) ??
          (parcels == null || parcels.isEmpty ? null : parcels.length),
      driverChecked: _truthy(
        json['driver_checked'] ??
            json['checked_by_driver'] ??
            json['driver_checked_at'],
      ),
      previousStatus: ShipmentStatus.fromValue(
        json['previous_status']?.toString(),
      ),
      heldAt: DateTime.tryParse(json['held_at']?.toString() ?? ''),
      holdReason: () {
        final reason = json['hold_reason']?.toString().trim();
        return (reason == null || reason.isEmpty) ? null : reason;
      }(),
    );
  }

  /// Sum only when EVERY parcel is weighed; a partial sum would
  /// understate the shipment, so it stays «لم يوزن بعد».
  static double? _sumParcelWeights(List<TripParcel>? parcels) {
    if (parcels == null || parcels.isEmpty) return null;
    var total = 0.0;
    for (final parcel in parcels) {
      final weight = parcel.weight;
      if (weight == null) return null;
      total += weight;
    }
    return total > 0 ? total : null;
  }

  @override
  List<Object?> get props => [
    id,
    trackingNumber,
    totalWeight,
    status,
    parcels,
    parcelsCount,
    driverChecked,
    previousStatus,
    heldAt,
    holdReason,
  ];
}

/// Which end of the trip the driver is checking shipments at:
/// [source] before the source keeper can depart the trip,
/// [destination] before the destination keeper can receive it.
enum DriverCheckStage {
  source('source', 'فرع الإرسال'),
  destination('destination', 'فرع التسليم');

  const DriverCheckStage(this.value, this.label);
  final String value;
  final String label;
}

/// A server flag that may arrive as bool / number / timestamp /
/// 'true' — anything present and not explicitly false counts.
bool _truthy(Object? value) => switch (value) {
  null => false,
  bool b => b,
  num n => n != 0,
  String t =>
    t.trim().isNotEmpty &&
        !const {'false', '0', 'no'}.contains(t.trim().toLowerCase()),
  _ => true,
};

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
    this.tripCode,
    this.driverCheckedSource = false,
    this.driverCheckedDestination = false,
    this.sourceBranchName,
    this.destinationBranchName,
    this.vehiclePlate,
    this.vehicleModel,
    this.vehicleCapacityKg,
    this.knownWeight,
    this.weighedShipmentsCount,
    this.unweighedShipmentsCount,
    this.departedAt,
    this.arrivedAt,
    this.previousStatus,
    this.heldAt,
    this.holdReason,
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
  final int? shipmentsCount;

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

  /// The ONE trip code / OTP for this trip (Ahmed, 2026-12-29):
  /// the same code the driver shows the source warehouse keeper
  /// and then the destination keeper. Issued with the assignment
  /// so it can ride the notification, the tasks list and the
  /// details before the trip even departs.
  final String? tripCode;

  /// The driver pressed «تم» after checking every shipment at the
  /// source — the gate the source keeper needs before departing.
  final bool driverCheckedSource;

  /// Same check at the destination, before the destination
  /// keeper can receive / complete the trip.
  final bool driverCheckedDestination;

  /// The code to show the keepers, whichever field carried it.
  String? get code => tripCode ?? transferCode;

  bool driverCheckedAt(DriverCheckStage stage) => switch (stage) {
    DriverCheckStage.source => driverCheckedSource,
    DriverCheckStage.destination => driverCheckedDestination,
  };

  /// The check stage the trip's status calls for, if any.
  DriverCheckStage? get checkStage => switch (status) {
    TripStatus.scheduled => DriverCheckStage.source,
    TripStatus.inProgress => DriverCheckStage.destination,
    _ => null,
  };

  /// Branch names as carried by the resource, when present.
  final String? sourceBranchName;
  final String? destinationBranchName;

  /// Vehicle identity/capacity as carried by the trip resource
  /// (flat `vehicle_plate`/`vehicle_model`/`vehicle_capacity_kg`
  /// or the nested `vehicle` object). Capacity is null when
  /// unspecified — never a fabricated 0.
  final String? vehiclePlate;
  final String? vehicleModel;
  final double? vehicleCapacityKg;

  /// Partial (known) weight and weighed/unweighed counts as
  /// reported by the backend. [knownWeight] is NEVER shown as the
  /// trip total while any shipment is still unweighed.
  final double? knownWeight;
  final int? weighedShipmentsCount;
  final int? unweighedShipmentsCount;

  final DateTime? departedAt;
  final DateTime? arrivedAt;

  /// Hold record while the trip is «معلقة» (`on_hold`): the
  /// status it returns to on resume, when it was held, and the
  /// optional reason the carrier gave. Null while not held.
  final TripStatus? previousStatus;
  final DateTime? heldAt;
  final String? holdReason;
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
    String? tripCode,
    bool? driverCheckedSource,
    bool? driverCheckedDestination,
    TripStatus? previousStatus,
    DateTime? heldAt,
    String? holdReason,
    bool clearHold = false,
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
    tripCode: tripCode ?? this.tripCode,
    driverCheckedSource: driverCheckedSource ?? this.driverCheckedSource,
    driverCheckedDestination:
        driverCheckedDestination ?? this.driverCheckedDestination,
    sourceBranchName: sourceBranchName,
    destinationBranchName: destinationBranchName,
    vehiclePlate: vehiclePlate,
    vehicleModel: vehicleModel,
    vehicleCapacityKg: vehicleCapacityKg,
    knownWeight: knownWeight,
    weighedShipmentsCount: weighedShipmentsCount,
    unweighedShipmentsCount: unweighedShipmentsCount,
    departedAt: departedAt ?? this.departedAt,
    arrivedAt: arrivedAt ?? this.arrivedAt,
    previousStatus: clearHold ? null : (previousStatus ?? this.previousStatus),
    heldAt: clearHold ? null : (heldAt ?? this.heldAt),
    holdReason: clearHold ? null : (holdReason ?? this.holdReason),
    notes: notes,
    shipments: shipments ?? this.shipments,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// Trip number for display — never the database id, and
  /// plain Arabic while the backend has not issued one.
  String get displayCode => tripNumber.trim().isNotEmpty
      ? tripNumber.trim()
      : 'رقم الرحلة غير متوفر بعد';

  /// Total weight with the labelled partial sum while some
  /// shipments are still unweighed — never silent, never a
  /// partial sum dressed as the total.
  String get weightLabel {
    if (totalWeight != null) return weightText;
    final known = knownWeight;
    if (known != null && known > 0 && (unweighedShipmentsCount ?? 0) > 0) {
      return 'لم يوزن بعد (المعروف حتى الآن ${Formatters.weightKg(known)})';
    }
    return weightText;
  }

  /// «شحنة واحدة» / «شحنتان» / «3 شحنات» — a one-shipment transfer
  /// trip reads naturally, never «1 شحنة». Unknown and zero keep
  /// their explicit labels, never a fabricated count.
  String get shipmentsText => switch (shipmentsCount) {
    null => 'غير معروف',
    0 => 'لا شحنات',
    final n => Formatters.shipments(n),
  };

  String get weightText => Formatters.weightText(totalWeight);

  /// «حمولة 1200 كجم» / «غير محددة» for the trip's vehicle.
  String get vehicleCapacityText {
    final capacity = vehicleCapacityKg;
    if (capacity == null || capacity <= 0) return 'غير محددة';
    return 'حمولة ${Formatters.weightKg(capacity)}';
  }

  bool get isScheduled => status == TripStatus.scheduled;
  bool get isInProgress => status == TripStatus.inProgress;
  bool get isCompleted => status == TripStatus.completed;
  bool get isOnHold => status == TripStatus.onHold;

  /// «تعليق» is offered only while «لم تُنجز» / «قيد الإنجاز»;
  /// «استئناف» only while «معلقة».
  bool get canHold => isScheduled || isInProgress;
  bool get canResume => isOnHold;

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
    // Counts/ids may arrive as strings; a missing/zero count with
    // loaded shipment rows falls back to the real row count.
    final parsedCount = Formatters.integer(json['shipments_count']);
    // Unknown stays unknown: a missing count with no loaded rows
    // is never fabricated as «0 شحنة» (Ahmed, 2026-12-28).
    // Cancelled shipments are not carried: a count derived
    // from loaded rows excludes them, like the weight does.
    final carriedCount = shipments
        ?.where((e) => e.status != ShipmentStatus.cancelled)
        .length;
    final shipmentsCount = (parsedCount == null || parsedCount < 0)
        ? carriedCount
        : (parsedCount == 0 && shipments != null && shipments.isNotEmpty
              ? carriedCount
              : parsedCount);
    final weighedCount = Formatters.integer(json['weighed_shipments_count']);
    final unweighedCount = Formatters.integer(
      json['unweighed_shipments_count'],
    );
    final knownWeight = Formatters.positiveWeight(json['known_weight']);
    final vehicle = json['vehicle'] is Map
        ? Map<String, dynamic>.from(json['vehicle'] as Map)
        : const <String, dynamic>{};
    String? text(Object? v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    return DriverTrip(
      id: Formatters.integer(json['id']) ?? 0,
      tripNumber: json['trip_number']?.toString() ?? '',
      sourceBranchId: Formatters.integer(json['source_branch_id']) ?? 0,
      destinationBranchId:
          Formatters.integer(json['destination_branch_id']) ?? 0,
      driverUserId: Formatters.integer(json['driver_user_id']) ?? 0,
      status:
          TripStatus.fromValue(json['status']?.toString()) ??
          TripStatus.scheduled,
      shipmentsCount: shipmentsCount,
      totalWeight: _resolveTotalWeight(
        serverTotal: Formatters.positiveWeight(json['total_weight']),
        knownWeight: knownWeight,
        shipments: shipments,
        shipmentsCount: shipmentsCount,
        unweighedCount: unweighedCount,
      ),
      kind: isTransfer ? TripKind.branchTransfer : TripKind.intercity,
      transferCode: _tripCodeOf(json['transfer_code']),
      tripCode: _tripCodeOf(
        json['trip_code'] ??
            json['otp_code'] ??
            json['trip_otp'] ??
            json['otp'] ??
            json['handover_code'] ??
            json['verification_code'] ??
            json['code'],
      ),
      driverCheckedSource: _checkedFor(json, DriverCheckStage.source),
      driverCheckedDestination: _checkedFor(json, DriverCheckStage.destination),
      sourceBranchName: _branchName(
        json['source_branch'],
        json['source_branch_name'],
      ),
      destinationBranchName: _branchName(
        json['destination_branch'],
        json['destination_branch_name'],
      ),
      vehiclePlate: text(
        json['vehicle_plate'] ??
            json['vehicle_number'] ??
            vehicle['plate_number'] ??
            vehicle['vehicle_number'],
      ),
      vehicleModel: text(json['vehicle_model'] ?? vehicle['model']),
      vehicleCapacityKg: Formatters.positiveWeight(
        json['vehicle_capacity_kg'] ??
            json['vehicle_max_load_kg'] ??
            vehicle['capacity_kg'] ??
            vehicle['max_load_kg'],
      ),
      knownWeight: knownWeight,
      weighedShipmentsCount: weighedCount,
      unweighedShipmentsCount: unweighedCount,
      departedAt: DateTime.tryParse(
        (json['departed_at'] ?? json['started_at'])?.toString() ?? '',
      ),
      arrivedAt: DateTime.tryParse(
        (json['arrived_at'] ?? json['completed_at'])?.toString() ?? '',
      ),
      previousStatus: TripStatus.fromValue(json['previous_status']?.toString()),
      heldAt: DateTime.tryParse(json['held_at']?.toString() ?? ''),
      holdReason: text(json['hold_reason']),
      notes: json['notes']?.toString(),
      shipments: shipments,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  /// Trip-total truth (intercity AND transfer alike): the total
  /// is real only once EVERY shipment is weighed. While any is
  /// unweighed — per the embedded rows or the backend's
  /// unweighed count — it stays null («لم يوزن بعد»); the partial
  /// known sum is never promoted to a total, and a server 0 is
  /// not a weighed load. Cancelled shipments are not carried,
  /// so they neither add weight nor block the total.
  static double? _resolveTotalWeight({
    required double? serverTotal,
    required double? knownWeight,
    required List<TripShipment>? shipments,
    required int? shipmentsCount,
    required int? unweighedCount,
  }) {
    if (unweighedCount != null && unweighedCount > 0) return null;
    final carried = shipments
        ?.where((e) => e.status != ShipmentStatus.cancelled)
        .toList();
    if (carried != null && carried.isNotEmpty) {
      // Rows loaded: trust them over a stale/partial server total.
      return _sumWeights(carried);
    }
    if (serverTotal != null) return serverTotal;
    // No rows and no server total: the known sum is the total
    // only when the backend says nothing is left unweighed.
    if (knownWeight != null &&
        (shipmentsCount ?? 0) > 0 &&
        unweighedCount == 0) {
      return knownWeight;
    }
    return null;
  }

  /// A plausible trip code: 4–8 digits, possibly embedded in a
  /// labelled string («رمز الرحلة: 482916»). Anything else (a
  /// status word, a trip number) is not a code.
  static String? _tripCodeOf(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (RegExp(r'^\d{4,8}$').hasMatch(text)) return text;
    return RegExp(r'(\d{6})').firstMatch(text)?.group(1);
  }

  /// `driver_checked` for one stage, defensively: stage-specific
  /// booleans/timestamps, a nested `driver_check` object, or the
  /// generic `driver_checked` / `driver_checked_at` read against
  /// the trip's current stage (scheduled → source, in progress →
  /// destination).
  static bool _checkedFor(Map<String, dynamic> json, DriverCheckStage stage) {
    final stageKeys = switch (stage) {
      DriverCheckStage.source => const [
        'driver_checked_source',
        'source_driver_checked',
        'driver_source_checked',
        'driver_checked_at_source',
        'source_driver_checked_at',
        'driver_source_checked_at',
        'pickup_driver_checked',
        'driver_checked_pickup_at',
      ],
      DriverCheckStage.destination => const [
        'driver_checked_destination',
        'destination_driver_checked',
        'driver_destination_checked',
        'driver_checked_at_destination',
        'destination_driver_checked_at',
        'driver_destination_checked_at',
        'delivery_driver_checked',
        'driver_checked_delivery_at',
      ],
    };
    for (final key in stageKeys) {
      if (_truthy(json[key])) return true;
    }
    for (final key in const ['driver_check', 'driver_checks', 'checks']) {
      final nested = json[key];
      if (nested is Map) {
        final stageMap = nested[stage.value];
        if (stageMap is Map &&
            (_truthy(stageMap['checked']) ||
                _truthy(stageMap['driver_checked']) ||
                _truthy(stageMap['checked_at']))) {
          return true;
        }
        if (_truthy(nested['${stage.value}_checked']) ||
            _truthy(nested['${stage.value}_checked_at'])) {
          return true;
        }
      }
    }
    // Generic flag: it describes the stage the trip is in now.
    final status = TripStatus.fromValue(json['status']?.toString());
    final currentStage = switch (status) {
      TripStatus.scheduled => DriverCheckStage.source,
      TripStatus.inProgress => DriverCheckStage.destination,
      _ => null,
    };
    if (currentStage == stage &&
        (_truthy(json['driver_checked']) ||
            _truthy(json['driver_checked_at']) ||
            _truthy(json['checked_by_driver']))) {
      return true;
    }
    return false;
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
    return total > 0 ? total : null;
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
    tripCode,
    driverCheckedSource,
    driverCheckedDestination,
    sourceBranchName,
    destinationBranchName,
    vehiclePlate,
    vehicleModel,
    vehicleCapacityKg,
    knownWeight,
    weighedShipmentsCount,
    unweighedShipmentsCount,
    departedAt,
    arrivedAt,
    previousStatus,
    heldAt,
    holdReason,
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
int? _positiveCount(Object? value) {
  final count = Formatters.integer(value);
  return count == null || count <= 0 ? null : count;
}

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
    final otp =
        json['otp_code']?.toString() ??
        json['trip_code']?.toString() ??
        trip.code ??
        '';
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
