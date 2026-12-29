import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

/// Where the driver currently is, as the server last recorded it
/// (updated at the warehouse-keeper OTP handovers). Every field is
/// nullable: before the first handover the server may know none of
/// them, and the UI then says so instead of inventing a place.
class DriverCurrentLocation extends Equatable {
  const DriverCurrentLocation({
    this.cityName,
    this.districtName,
    this.branchName,
  });

  final String? cityName;
  final String? districtName;

  /// The branch the driver is at / nearest to, by name (never an ID).
  final String? branchName;

  bool get isEmpty =>
      (cityName == null || cityName!.isEmpty) &&
      (districtName == null || districtName!.isEmpty) &&
      (branchName == null || branchName!.isEmpty);

  /// «صنعاء - معين», or whichever part the server actually sent.
  String? get cityDistrictLabel {
    final parts = [
      if (cityName != null && cityName!.trim().isNotEmpty) cityName!.trim(),
      if (districtName != null && districtName!.trim().isNotEmpty)
        districtName!.trim(),
    ];
    return parts.isEmpty ? null : parts.join(' - ');
  }

  @override
  List<Object?> get props => [cityName, districtName, branchName];
}

/// The signed-in user, mirroring the backend's `UserResource`.
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.phone,
    this.gender,
    this.status,
    this.role,
    this.identityType,
    this.identityNumber,
    this.identityExpiryDate,
    this.accountVerifiedAt,
    this.currentLocation,
    this.availability,
  });

  final int id;
  final String fullName;
  final String phone;
  final Gender? gender;
  final UserStatus? status;
  final UserRole? role;
  final IdentityType? identityType;
  final String? identityNumber;
  final String? identityExpiryDate;
  final String? accountVerifiedAt;

  /// Server-recorded current location («الموقع الحالي» in settings).
  final DriverCurrentLocation? currentLocation;

  /// Server-recorded availability: متاح / في رحلة.
  final DriverAvailability? availability;

  bool get isDriver => role == UserRole.driver;
  bool get isActive => status == UserStatus.active;

  /// First name only, for the home greeting («مرحباً محمد»).
  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed.split(RegExp(r'\s+')).first;
  }

  /// First letter of the name, for avatar placeholders.
  String get initial => fullName.trim().isEmpty ? '؟' : fullName.trim()[0];

  @override
  List<Object?> get props => [
    id,
    fullName,
    phone,
    gender,
    status,
    role,
    identityType,
    identityNumber,
    identityExpiryDate,
    accountVerifiedAt,
    currentLocation,
    availability,
  ];
}
