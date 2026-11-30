/// Home feature — the driver app's main shell and screens
/// (الرئيسية، التحقق من الشحنات، إدارة السيارات، سجل الرحلات،
/// حسابي), built 1:1 from the approved designs on top of the shared
/// `core/` and brand theme copied from ydan-biad-mobile.
///
/// All data is sample data (see the entities) — the backend has no
/// driver/trips API yet.
library;

export 'domain/entities/driver_profile.dart';
export 'domain/entities/driver_trip.dart';
export 'domain/entities/shipment_item.dart';
export 'domain/entities/vehicle.dart';
export 'presentation/screens/home_screen.dart';
export 'presentation/screens/home_shell.dart';
export 'presentation/screens/profile_screen.dart';
export 'presentation/screens/shipment_verification_screen.dart';
export 'presentation/screens/trip_details_screen.dart';
export 'presentation/screens/trips_screen.dart';
export 'presentation/screens/vehicles_screen.dart';
export 'presentation/widgets/driver_bottom_nav.dart';
export 'presentation/widgets/home_chrome.dart';
