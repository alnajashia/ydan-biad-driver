/// A driver's inter-city trip (رحلة) with its scheduled shipments.
///
/// Sample data taken from the approved designs — see [DriverProfile]
/// for why the feature ships with sample values instead of an API.
class DriverTrip {
  const DriverTrip({
    required this.code,
    required this.fromCity,
    required this.toCity,
    required this.shipmentsCount,
    required this.weightKg,
    this.driverName,
    this.vehicleName,
    this.shipmentsLabel,
    this.dateLabel,
  });

  /// Trip code without the leading '#', e.g. `R105` / `56789`.
  final String code;

  final String fromCity;
  final String toCity;

  final int shipmentsCount;
  final int weightKg;

  /// Shown on «تفاصيل الرحلة» («أحمد النجاشي»).
  final String? driverName;

  /// Shown on «سجل الرحلات» for the active trip («Toyota Hiace»).
  final String? vehicleName;

  /// Overrides the default «N شحنة» label when the design words it
  /// differently («12 شحنة مجدولة»).
  final String? shipmentsLabel;

  /// «أمس» / «18 سبتمبر» on completed trips.
  final String? dateLabel;

  String get displayCode => '#$code';

  String get shipmentsText => shipmentsLabel ?? '$shipmentsCount شحنة';

  String get weightText => '$weightKg كجم';

  /// The «الرحلة القادمة» card on the home screen.
  static const DriverTrip next = DriverTrip(
    code: 'R105',
    fromCity: 'صنعاء',
    toCity: 'تعز',
    shipmentsCount: 30,
    weightKg: 80,
  );

  /// The trip opened by «تفاصيل الرحلة» in the designs.
  static const DriverTrip details = DriverTrip(
    code: '56789',
    fromCity: 'عمران',
    toCity: 'تعز',
    shipmentsCount: 20,
    weightKg: 0,
    driverName: 'أحمد النجاشي',
  );

  /// The «الرحلة النشطة / القادمة» card on «سجل الرحلات».
  static const DriverTrip active = DriverTrip(
    code: 'R105',
    fromCity: 'صنعاء',
    toCity: 'تعز',
    shipmentsCount: 12,
    weightKg: 850,
    vehicleName: 'Toyota Hiace',
    shipmentsLabel: '12 شحنة مجدولة',
  );

  /// Completed trips listed under «رحلات سابقة (مكتملة)».
  static const List<DriverTrip> completed = [
    DriverTrip(
      code: 'R104',
      fromCity: 'صنعاء',
      toCity: 'إب',
      shipmentsCount: 0,
      weightKg: 0,
      dateLabel: 'أمس',
    ),
    DriverTrip(
      code: 'R103',
      fromCity: 'صنعاء',
      toCity: 'الحديدة',
      shipmentsCount: 0,
      weightKg: 0,
      dateLabel: '18 سبتمبر',
    ),
  ];
}
