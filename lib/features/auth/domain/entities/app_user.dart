import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_enums.dart';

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
  ];
}
