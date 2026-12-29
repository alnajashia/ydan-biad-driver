import '../../../../core/constants/api_keys.dart';
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/app_user.dart';

/// Parses the backend's `UserResource` JSON into an [AppUser].
///
/// Current location + availability (Ahmed, 2026-12-29) are parsed
/// defensively because the backend field was landing in parallel.
/// Accepted shapes, in priority order:
///
/// * canonical (GET /me, backend merged 2026-12-29):
///   `user.current_location: {city_name, district_name,
///   branch_name}` plus `availability_status` /
///   `availability_label` (متاح / في رحلة);
/// * nested objects: `current_location: {city: {name}, district:
///   {name}, branch: {name}}` (also `current_branch` /
///   `nearest_branch`, whose own `city_name` / `district_name` /
///   nested city/district fill gaps);
/// * flat keys on the user: `current_city_name`,
///   `current_district_name`, `current_branch_name` /
///   `nearest_branch_name`, `is_available` / `available` /
///   `on_trip` / `is_on_trip`;
/// * the same under a `driver`, `employee` or `profile` object.
///
/// Unknown / absent values stay null — the UI shows «لم يحدد بعد»
/// rather than inventing a place, and never shows a raw ID.
abstract final class UserModel {
  static AppUser fromJson(Map<String, dynamic> json) {
    final location = _currentLocation(json);
    return AppUser(
      id: (json[UserKeys.id] as num?)?.toInt() ?? 0,
      fullName: json[UserKeys.fullName]?.toString() ?? '',
      phone: json[UserKeys.phone]?.toString() ?? '',
      gender: Gender.fromValue(json[UserKeys.gender]),
      status: UserStatus.fromValue(json[UserKeys.status]),
      role: UserRole.fromValue(json[UserKeys.role]),
      identityType: IdentityType.fromValue(json[UserKeys.identityType]),
      identityNumber: json[UserKeys.identityNumber]?.toString(),
      identityExpiryDate: json[UserKeys.identityExpiryDate]?.toString(),
      accountVerifiedAt: json[UserKeys.accountVerifiedAt]?.toString(),
      currentLocation: location,
      availability: _availability(json),
    );
  }

  static Map<String, dynamic> toJson(AppUser user) => {
    UserKeys.id: user.id,
    UserKeys.fullName: user.fullName,
    UserKeys.phone: user.phone,
    UserKeys.gender: user.gender?.value,
    UserKeys.status: user.status?.value,
    UserKeys.role: user.role?.value,
    UserKeys.identityType: user.identityType?.value,
    UserKeys.identityNumber: user.identityNumber,
    UserKeys.identityExpiryDate: user.identityExpiryDate,
    UserKeys.accountVerifiedAt: user.accountVerifiedAt,
    if (user.currentLocation != null && !user.currentLocation!.isEmpty)
      UserKeys.currentLocation: {
        UserKeys.cityName: user.currentLocation!.cityName,
        UserKeys.districtName: user.currentLocation!.districtName,
        UserKeys.branchName: user.currentLocation!.branchName,
      },
    if (user.availability != null)
      UserKeys.availability: user.availability!.value,
  };

  /// Every map that may carry location / availability fields, most
  /// specific first: each `current_location` object, then its owner.
  static List<Map<String, dynamic>> _containers(Map<String, dynamic> json) {
    final containers = <Map<String, dynamic>>[];
    void addOwner(Map<String, dynamic> owner) {
      final nested = _asMap(owner[UserKeys.currentLocation]);
      if (nested != null) containers.add(nested);
      containers.add(owner);
    }

    addOwner(json);
    for (final key in const ['driver', 'employee', 'profile']) {
      final owner = _asMap(json[key]);
      if (owner != null) addOwner(owner);
    }
    return containers;
  }

  static DriverCurrentLocation? _currentLocation(Map<String, dynamic> json) {
    String? city;
    String? district;
    String? branch;
    for (final container in _containers(json)) {
      city ??= _nameOf(container, const [
        UserKeys.cityName,
        'current_city_name',
        'current_city',
        'city',
      ]);
      district ??= _nameOf(container, const [
        UserKeys.districtName,
        'current_district_name',
        'current_district',
        'district',
      ]);
      branch ??= _nameOf(container, const [
        UserKeys.branchName,
        'current_branch_name',
        'nearest_branch_name',
        'current_branch',
        'nearest_branch',
        'branch',
      ]);
      // A branch object may itself carry its city / district.
      for (final key in const ['current_branch', 'nearest_branch', 'branch']) {
        final branchMap = _asMap(container[key]);
        if (branchMap == null) continue;
        city ??= _nameOf(branchMap, const [UserKeys.cityName, 'city']);
        district ??= _nameOf(branchMap, const [
          UserKeys.districtName,
          'district',
        ]);
      }
      if (city != null && district != null && branch != null) break;
    }
    final location = DriverCurrentLocation(
      cityName: city,
      districtName: district,
      branchName: branch,
    );
    return location.isEmpty ? null : location;
  }

  static DriverAvailability? _availability(Map<String, dynamic> json) {
    for (final container in _containers(json)) {
      for (final key in const [
        UserKeys.availability,
        'availability_status',
        'availability_label',
        'driver_availability',
        'is_available',
        'available',
      ]) {
        final parsed = DriverAvailability.fromValue(container[key]);
        if (parsed != null) return parsed;
      }
      // Inverse flags: on_trip / is_on_trip true means في رحلة.
      for (final key in const ['on_trip', 'is_on_trip', 'in_trip']) {
        final value = container[key];
        if (value is bool) {
          return value
              ? DriverAvailability.onTrip
              : DriverAvailability.available;
        }
        if (value is num) {
          return value != 0
              ? DriverAvailability.onTrip
              : DriverAvailability.available;
        }
      }
    }
    return null;
  }

  /// A display name from the first of [keys] that holds one: either
  /// a plain string, or an object with `name` / `name_ar` / `label`.
  /// Numbers (IDs) are never treated as names.
  static String? _nameOf(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      final nested = _asMap(value);
      if (nested != null) {
        for (final nameKey in const ['name', 'name_ar', 'label', 'title']) {
          final name = nested[nameKey];
          if (name is String && name.trim().isNotEmpty) return name.trim();
        }
      }
    }
    return null;
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}
