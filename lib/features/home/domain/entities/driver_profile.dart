/// The signed-in driver, as shown on «الرئيسية» and «حسابي».
///
/// Sample data taken from the approved designs — there is no
/// driver/trips API in the ydan-biad backend yet, so the home feature
/// ships with these models and the sample values in
/// [DriverProfile.sample], ready to be wired to an API later.
class DriverProfile {
  const DriverProfile({
    required this.firstName,
    required this.fullName,
    required this.roleLabel,
    required this.verifiedRoleLabel,
    required this.phone,
    required this.rating,
    required this.totalTrips,
    required this.registeredVehicles,
    required this.weekTrips,
    required this.weekCompleted,
  });

  /// Short name used in the home greeting («مرحباً محمد»).
  final String firstName;
  final String fullName;

  /// «سائق وناقل» under the home greeting.
  final String roleLabel;

  /// «سائق وناقل معتمد» on the profile screen.
  final String verifiedRoleLabel;

  final String phone;
  final double rating;
  final int totalTrips;
  final int registeredVehicles;
  final int weekTrips;
  final int weekCompleted;

  static const DriverProfile sample = DriverProfile(
    firstName: 'محمد',
    fullName: 'محمد أحمد',
    roleLabel: 'سائق وناقل',
    verifiedRoleLabel: 'سائق وناقل معتمد',
    phone: '777 123 456',
    rating: 4.9,
    totalTrips: 48,
    registeredVehicles: 3,
    weekTrips: 3,
    weekCompleted: 12,
  );
}
