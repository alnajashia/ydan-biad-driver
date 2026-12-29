/// JSON field names, copied 1:1 from the backend's FormRequests,
/// DTOs and API Resources — never invent a key that is not here.
abstract final class AuthKeys {
  static const String user = 'user';
  static const String message = 'message';
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String tokenType = 'token_type';
  static const String expiresIn = 'expires_in';
  static const String errors = 'errors';
}

/// `UserResource::toArray()` on the backend.
abstract final class UserKeys {
  static const String id = 'id';
  static const String fullName = 'full_name';
  static const String phone = 'phone';
  static const String password = 'password';
  static const String passwordConfirmation = 'password_confirmation';
  static const String currentPassword = 'current_password';
  // Reset (POST /auth/reset-password) and change (POST
  // /me/password) take the new password under these keys, NOT
  // password/password_confirmation (those are login/register).
  static const String newPassword = 'new_password';
  static const String newPasswordConfirmation = 'new_password_confirmation';
  static const String code = 'code';
  static const String gender = 'gender';
  static const String status = 'status';
  static const String role = 'role';
  static const String identityType = 'identity_type';
  static const String identityNumber = 'identity_number';
  static const String identityFrontImage = 'identity_front_image';
  static const String identityBackImage = 'identity_back_image';
  static const String identityExpiryDate = 'identity_expiry_date';
  static const String accountVerifiedAt = 'account_verified_at';
  static const String customer = 'customer';
  // Driver current location + availability (Ahmed, 2026-12-29).
  // Canonical shape on /user (and /me):
  //   current_location: {city_name, district_name, branch_name}
  //   availability: 'available' | 'on_trip'
  // UserModel also accepts the defensive variants named there.
  static const String currentLocation = 'current_location';
  static const String cityName = 'city_name';
  static const String districtName = 'district_name';
  static const String branchName = 'branch_name';
  static const String availability = 'availability';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
}

/// `customers` table / CustomerResource fields on the backend.
abstract final class CustomerKeys {
  static const String id = 'id';
  static const String userId = 'user_id';
  static const String phoneVerificationCode = 'phone_verification_code';
  static const String phoneVerifiedAt = 'phone_verified_at';
  static const String verificationCodeSentAt = 'verification_code_sent_at';
  static const String verificationCodeExpiresAt =
      'verification_code_expires_at';
  static const String city = 'city';
  static const String district = 'district';
  static const String currentAddress = 'current_address';
  static const String latitude = 'latitude';
  static const String longitude = 'longitude';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
}

/// Laravel paginated resource collections:
/// `{data: [...], links: {...}, meta: {current_page, ...}}`.
abstract final class PaginationKeys {
  static const String data = 'data';
  static const String meta = 'meta';
  static const String currentPage = 'current_page';
  static const String lastPage = 'last_page';
  static const String perPage = 'per_page';
  static const String total = 'total';
}
