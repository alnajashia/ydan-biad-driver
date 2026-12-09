import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';

/// The trip OTPs the driver holds, kept in the platform secure
/// store — one 6-digit code per trip, issued by POST
/// /trips/{id}/depart and required again by POST /trips/{id}/arrive.
///
/// The code is also in the driver's depart notification, so a lost
/// local copy is recoverable from the notifications list; storage
/// here is what lets the details screen prefill the arrive code and
/// show the «waiting for handover» state without another fetch.
class TripOtpStore {
  TripOtpStore(this._storage);
  final FlutterSecureStorage _storage;

  /// 6 digits, or `null` when the code is not a plausible trip OTP.
  static String? normalize(String? raw) {
    if (raw == null) return null;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    return digits.length == 6 ? digits : null;
  }

  Future<void> saveOtp(int tripId, String otpCode) async {
    final code = normalize(otpCode);
    if (code == null) return;
    try {
      await _storage.write(key: StorageKeys.tripOtp(tripId), value: code);
    } catch (_) {
      throw const CacheException('Failed to persist the trip code');
    }
  }

  Future<String?> readOtp(int tripId) async {
    try {
      return normalize(await _storage.read(key: StorageKeys.tripOtp(tripId)));
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteOtp(int tripId) async {
    try {
      await _storage.delete(key: StorageKeys.tripOtp(tripId));
    } catch (_) {
      // The code is single-use per trip; a stale copy is harmless
      // once the trip is completed, so never fail the arrive flow.
    }
  }
}
