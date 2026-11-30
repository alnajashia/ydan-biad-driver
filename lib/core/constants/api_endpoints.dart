/// Laravel (ydan-biad) API endpoints — verified against the backend
/// repo `alnajashia/ydan-biad` (routes/api.php, main @ 04db890).
/// Paths only, without the base URL (which already ends in `/api`).
abstract final class ApiEndpoints {
  // Public (throttled: register 10/min, login & refresh 5/min)
  static const String register = '/register';
  static const String login = '/login';
  static const String refresh = '/auth/refresh';

  // Authenticated (Sanctum)
  static const String logout = '/logout';
  static const String logoutAll = '/logout-all';

  /// Current user as a UserResource (`{"data": {...}}`).
  /// NOTE: `/me` also exists in the backend routes but its controller
  /// method is missing on backend main — prefer this endpoint.
  static const String currentUser = '/user';
  static const String me = '/me';

  // Users — admin only (role:admin), accounts must be active
  static const String users = '/users';
  static String userById(Object id) => '/users/$id';
  static String activateUser(Object id) => '/users/$id/activate';
  static String suspendUser(Object id) => '/users/$id/suspend';

  // Customers (account.active)
  static const String customers = '/customers';
  static String customerById(Object id) => '/customers/$id';
}
