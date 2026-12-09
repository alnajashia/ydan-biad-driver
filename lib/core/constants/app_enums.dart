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
  inProgress('in_progress', 'في الطريق'),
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
  pending('pending', 'قيد الانتظار'),
  withPickupCourier(
    'with_pickup_courier',
    'عند الموصل (مدينة المرسل)',
  ),
  inTransit('in_transit', 'قيد النقل'),
  atBranch('at_branch', 'في الفرع'),
  inWarehouse('in_warehouse', 'في المستودع'),
  outForDelivery('out_for_delivery', 'خرجت للتوصيل'),
  arrivedAtDestinationBranch(
    'arrived_at_destination_branch',
    'وصلت إلى فرع الوجهة',
  ),
  awaitingDelivery('awaiting_delivery', 'بانتظار التسليم'),
  delivered('delivered', 'تم التسليم'),
  rejected('rejected', 'مرفوضة'),
  cancelled('cancelled', 'ملغاة');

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
