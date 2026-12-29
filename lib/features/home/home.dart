/// Home feature — the driver app's main shell and screens
/// (الرئيسية، التحقق من الشحنات، إدارة السيارات، سجل الرحلات،
/// حسابي), built 1:1 from the approved designs on top of the
/// shared `core/` and brand theme copied from ydan-biad-mobile.
///
/// All data is real: trips and vehicles come from the backend's
/// driver endpoints (GET /driver/trips, GET/POST/PATCH /driver/vehicles),
/// branch names from the public reference data.
library;

export 'data/datasources/trip_otp_store.dart';
export 'domain/entities/branch_directory.dart';
export 'domain/entities/branch_ref.dart';
export 'domain/entities/driver_trip.dart';
export 'domain/entities/vehicle.dart';
export 'domain/repositories/driver_repository.dart';
export 'home_injection.dart';
export 'presentation/cubit/trip_details_cubit.dart';
export 'presentation/cubit/trips_cubit.dart';
export 'presentation/cubit/vehicles_cubit.dart';
export 'presentation/screens/home_screen.dart';
export 'presentation/screens/home_shell.dart';
export 'presentation/screens/profile_screen.dart';
export 'presentation/screens/shipment_verification_screen.dart';
export 'presentation/screens/trip_details_screen.dart';
export 'presentation/screens/trip_success_screen.dart';
export 'presentation/screens/trips_screen.dart';
export 'presentation/screens/vehicle_form_screen.dart';
export 'presentation/screens/vehicles_screen.dart';
export 'presentation/widgets/driver_bottom_nav.dart';
export 'presentation/widgets/home_chrome.dart';
