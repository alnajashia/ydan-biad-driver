/// App-wide layout constants. For spacing/radius tokens use
/// `AppSpacing` / `AppRadius` from the theme; this file only holds
/// structural values shared across features.
abstract final class AppConstants {
  static const double pagePadding = 20;
  static const double buttonHeight = 56;
  static const double fieldHeight = 56;
  static const double appBarHeight = 64;

  /// Laravel default page size used by the backend (`per_page` 1–100).
  static const int defaultPageSize = 15;
}
