/// One shipment the driver must verify before starting a trip,
/// as shown in «التحقق من الشحنات» (#12525).
class ShipmentItem {
  const ShipmentItem({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  /// The three shipments of task #12525, 1:1 from the design
  /// (the «لابتوب» subtitle is repeated in the design for all three).
  static const List<ShipmentItem> sample = [
    ShipmentItem(title: 'اجهزة الكترونية', subtitle: 'لابتوب'),
    ShipmentItem(title: 'ملابس', subtitle: 'لابتوب'),
    ShipmentItem(title: 'اجهزة الكترونية', subtitle: 'لابتوب'),
  ];

  /// Task number shown at the top of the verification screen.
  static const String taskCode = '#12525';
}
