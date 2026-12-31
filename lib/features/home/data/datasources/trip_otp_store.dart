import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/constants/storage_keys.dart';

/// Read-only access to a trip code an older build stored in the
/// platform secure store. The driver no longer starts a trip
/// himself (the warehouse keepers' handovers do), so nothing
/// writes here any more; a stored code is still read back so
/// the driver can show it to both keepers when the trip
/// response does not carry it.
class TripOtpStore {
  TripOtpStore(this._storage);
  final FlutterSecureStorage _storage;

  /// 6 digits, or `null` when the code is not a plausible trip OTP.
  static String? normalize(String? raw) {
    if (raw == null) return null;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    return digits.length == 6 ? digits : null;
  }

  Future<String?> readOtp(int tripId) async {
    try {
      return normalize(await _storage.read(key: StorageKeys.tripOtp(tripId)));
    } catch (_) {
      return null;
    }
  }
}
