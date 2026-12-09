import '../../../../core/constants/api_keys.dart';
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/app_user.dart';

/// Parses the backend's `UserResource` JSON into an [AppUser].
abstract final class UserModel {
  static AppUser fromJson(Map<String, dynamic> json) => AppUser(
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
  );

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
  };
}
