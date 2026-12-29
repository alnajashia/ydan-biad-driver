/// Mirrors of the backend's PHP enums (app/Features/Users/Domain/Enums)
/// with their exact string values and Arabic display labels.
enum Gender {
  male('male', 'ذكر'),
  female('female', 'إنثى');

  const Gender(this.value, this.label);
  final String value;
  final String label;

  static Gender? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

enum IdentityType {
  nationalId('national_id', 'بطاقة شخصية'),
  passport('passport', 'جواز سفر');

  const IdentityType(this.value, this.label);
  final String value;
  final String label;

  static IdentityType? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

enum UserRole {
  admin('admin', 'مدير'),
  employee('employee', 'موظف'),
  customer('customer', 'عميل'),
  courier('courier', 'موصّل'),
  driver('driver', 'سائق');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

enum UserStatus {
  active('active', 'مفعّل'),
  inactive('inactive', 'غير مفعّل'),
  suspended('suspended', 'موقوف');

  const UserStatus(this.value, this.label);
  final String value;
  final String label;

  static UserStatus? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;

  bool get isActive => this == UserStatus.active;
}

/// Mirror of the backend's `TripStatus` enum
/// (app/Features/Trips/Domain/Enums) with Arabic display labels.
enum TripStatus {
  scheduled('scheduled', 'مجدولة'),
  inProgress('in_progress', 'قيد الإنجاز'),
  completed('completed', 'مكتملة'),
  cancelled('cancelled', 'ملغاة');

  const TripStatus(this.value, this.label);
  final String value;
  final String label;

  static TripStatus? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// Mirror of the backend's `ShipmentStatus` enum
/// (app/Features/Customers/Domain/Enums) with Arabic display labels.
enum ShipmentStatus {
  awaitingPickup('awaiting_pickup', 'عند المرسل'),
  toSourceBranch('to_source_branch', 'في طريقها إلى فرع الإرسال'),
  atSourceBranch('at_source_branch', 'في فرع الإرسال'),
  inTransit('in_transit', 'في الطريق إلى فرع الوجهة'),
  atDestinationBranch('at_destination_branch', 'في فرع الوجهة'),
  outForDelivery('out_for_delivery', 'في طريقها إلى المستلم'),
  delivered('delivered', 'تم التسليم'),
  cancelled('cancelled', 'ملغاة'),
  onHold('on_hold', 'معلقة');

  const ShipmentStatus(this.value, this.label);
  final String value;
  final String label;

  static ShipmentStatus? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// Mirror of the backend's `VehicleType` enum
/// (app/Features/Fleet/Domain/Enums) with Arabic display labels.
enum VehicleType {
  truck('truck', 'شاحنة نقل'),
  van('van', 'فان'),
  pickup('pickup', 'بيك أب'),
  motorcycle('motorcycle', 'دراجة نارية');

  const VehicleType(this.value, this.label);
  final String value;
  final String label;

  static VehicleType? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// Mirror of the backend's `VehicleStatus` enum
/// (app/Features/Fleet/Domain/Enums) with Arabic display labels.
enum VehicleStatus {
  active('active', 'نشطة'),
  maintenance('maintenance', 'في الصيانة'),
  inactive('inactive', 'غير نشطة');

  const VehicleStatus(this.value, this.label);
  final String value;
  final String label;

  static VehicleStatus? fromValue(Object? v) =>
      values.where((e) => e.value == v).firstOrNull;
}

/// The driver's availability as the server records it (Ahmed,
/// 2026-12-29): متاح when he is at a branch / free, في رحلة while a
/// trip is under way. Parsed defensively — the backend payload may
/// carry a string, a bool, or a number under several key names.
enum DriverAvailability {
  available('available', 'متاح'),
  onTrip('on_trip', 'في رحلة');

  const DriverAvailability(this.value, this.label);
  final String value;
  final String label;

  static DriverAvailability? fromValue(Object? v) {
    if (v is bool) return v ? available : onTrip;
    if (v is num) return v != 0 ? available : onTrip;
    if (v is Map) {
      for (final key in const [
        'status',
        'value',
        'availability',
        'is_available',
        'available',
      ]) {
        final parsed = fromValue(v[key]);
        if (parsed != null) return parsed;
      }
      return null;
    }
    if (v == null) return null;
    final text = v
        .toString()
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
    return switch (text) {
      'available' || 'free' || 'idle' || 'true' || '1' || 'متاح' => available,
      'on_trip' ||
      'in_trip' ||
      'on_a_trip' ||
      'busy' ||
      'in_progress' ||
      'delivering' ||
      'false' ||
      '0' ||
      'في_رحلة' => onTrip,
      _ => null,
    };
  }
}
