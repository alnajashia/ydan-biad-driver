/// A vehicle registered to the driver, as shown in «إدارة السيارات».
class Vehicle {
  const Vehicle({
    required this.name,
    required this.capacityKg,
    required this.currentDetails,
  });

  final String name;
  final int capacityKg;

  /// Details line shown on the «السيارة المستخدمة حالياً» card when
  /// this vehicle is the active one.
  final String currentDetails;

  String get capacityText => 'حمولة $capacityKg كجم';

  static const List<Vehicle> sample = [
    Vehicle(
      name: 'Toyota Hiace',
      capacityKg: 1200,
      currentDetails: '2018 • لوحة 12345',
    ),
    Vehicle(
      name: 'Toyota Hilux',
      capacityKg: 1000,
      currentDetails: 'حمولة 1000 كجم',
    ),
    Vehicle(
      name: 'شاحنة نقل',
      capacityKg: 3000,
      currentDetails: 'حمولة 3000 كجم',
    ),
  ];
}
