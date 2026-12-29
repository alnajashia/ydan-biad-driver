/// Laravel (ydan-biad) API endpoints — verified against the backend
/// tree `~/workspace/backend-phase1` (routes/api.php, phases 1–7).
/// Paths only, without the base URL (which already ends in `/api`).
abstract final class ApiEndpoints {
  // Public (throttled: register 10/min, login & refresh 5/min)
  static const String register = '/register';
  static const String login = '/login';
  static const String refresh = '/auth/refresh';

  // Password recovery / change (Ahmed, 2026-12-17). Forgot + reset
  // are public (phone is the identity; the reset code arrives by
  // SMS); changing the password (POST /me/password) needs the
  // signed-in session.
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/me/password';

  // Authenticated (Sanctum)
  static const String logout = '/logout';
  static const String logoutAll = '/logout-all';

  /// Current user. GET /me is canonical (backend merged
  /// 2026-12-29): `{user: {..., current_location: {city_name,
  /// district_name, branch_name}, availability_status,
  /// availability_label}}`. GET /user is the older shape, kept
  /// only as a 404 fallback.
  static const String me = '/me';
  static const String currentUser = '/user';

  // Users — admin only (role:admin), accounts must be active
  static const String users = '/users';
  static String userById(Object id) => '/users/$id';
  static String activateUser(Object id) => '/users/$id/activate';
  static String suspendUser(Object id) => '/users/$id/suspend';

  // Customers (account.active)
  static const String customers = '/customers';
  static String customerById(Object id) => '/customers/$id';

  // Driver self-service (role:driver) — my trips and my vehicle(s).
  static const String driverTrips = '/driver/trips';
  static String driverTripById(Object id) => '/driver/trips/$id';

  /// Driver shipment check («تم», Ahmed 2026-12-29): POST
  /// {checked_shipment_ids: [all]}. The source keeper cannot
  /// depart the trip until the source check lands; the
  /// destination keeper cannot receive it until the destination
  /// check lands (the server reads the stage from the trip).
  static String driverTripConfirmShipments(Object id) =>
      '/driver/trips/$id/confirm-shipments';
  static String driverTransferTripConfirmShipments(Object id) =>
      '/driver/transfer-trips/$id/confirm-shipments';
  static const String driverVehicle = '/driver/vehicle';

  // Flexible branch-to-branch transfer trips assigned to this
  // driver (Ahmed, 2026-12-28): 1..n shipments, same-city allowed.
  // Read-only for the driver: the source branch's warehouse keeper
  // hands the batch over (that starts the trip and issues the
  // transfer code), and the destination keeper confirms receipt
  // with the code the driver gives him.
  static const String driverTransferTrips = '/driver/transfer-trips';
  static String driverTransferTripById(Object id) =>
      '/driver/transfer-trips/$id';

  // Trip lifecycle transitions (role:admin,employee,driver; the
  // assigned driver may depart/arrive his own trips).
  static String tripDepart(Object id) => '/trips/$id/depart';
  static String tripArrive(Object id) => '/trips/$id/arrive';

  // Shared notifications (every authenticated active user).
  static const String notifications = '/notifications';
  static String notificationRead(Object id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';

  // Public reference data (branch names for trip routes).
  static const String referenceBranches = '/customer/reference/branches';
}
