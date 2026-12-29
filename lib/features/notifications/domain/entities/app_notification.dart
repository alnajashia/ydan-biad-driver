/// One notification row from GET /notifications (the shared
/// notifications resource used by every staff role).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    this.shipmentId,
    this.createdAt,
    this.tripCode,
    this.tripNumber,
  });

  final int id;
  final int? shipmentId;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;

  /// The trip code / OTP carried structurally by the payload
  /// (`trip_code` / `otp_code` / `code`, possibly under `data`),
  /// when the server sends it that way.
  final String? tripCode;

  /// The trip number (`TRP-…`) when the payload carries it.
  final String? tripNumber;

  /// The trip OTP carried by this notification, when it is one.
  /// The depart notification's body reads «رمز الرحلة: 482916. …» —
  /// the same code the depart response returns, so the driver can
  /// re-read it here if the local copy is gone. `null` for every
  /// other notification (and for bodies without a 6-digit code).
  String? get tripOtp {
    if (tripCode != null && tripCode!.isNotEmpty) return tripCode;
    // Body variants: «رمز الرحلة: 482916», «رمز التسليم 482916»,
    // «الكود: 482916» — the same code for both keepers.
    final match = RegExp(
      r'(?:رمز الرحلة|رمز التسليم|رمز الاستلام|الكود|الرمز)\s*[:：]?\s*(\d{6})',
    ).firstMatch(body);
    if (match != null) return match.group(1);
    final titleMatch = RegExp(
      r'(?:رمز الرحلة|رمز التسليم|الكود)\s*[:：]?\s*(\d{6})',
    ).firstMatch(title);
    return titleMatch?.group(1);
  }

  /// Trip number from the payload, else from the body («TRP-000105»).
  String? get displayTripNumber =>
      tripNumber ??
      RegExp(r'(TRP-\d+|TRF-\d+)').firstMatch('$title $body')?.group(1);

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    isRead: isRead ?? this.isRead,
    shipmentId: shipmentId,
    createdAt: createdAt,
    tripCode: tripCode,
    tripNumber: tripNumber,
  );

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    // Structured trip fields may sit at the top level or under a
    // `data` / `trip` object (the backend shape was landing in
    // parallel with the trip-code notification).
    final containers = <Map<String, dynamic>>[json];
    for (final key in const ['data', 'trip', 'transfer_trip', 'payload']) {
      final nested = json[key];
      if (nested is Map) containers.add(Map<String, dynamic>.from(nested));
    }
    String? pick(List<String> keys) {
      for (final container in containers) {
        for (final key in keys) {
          final value = container[key]?.toString().trim();
          if (value != null && value.isNotEmpty) return value;
        }
      }
      return null;
    }

    final rawCode = pick(const [
      'trip_code',
      'otp_code',
      'trip_otp',
      'otp',
      'handover_code',
      'transfer_code',
      'code',
    ]);
    final code = rawCode == null
        ? null
        : (RegExp(r'^\d{4,8}$').hasMatch(rawCode)
              ? rawCode
              : RegExp(r'(\d{6})').firstMatch(rawCode)?.group(1));
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      shipmentId: (json['shipment_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      isRead: json['is_read'] == true || json['is_read'] == 1,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      tripCode: code,
      tripNumber: pick(const ['trip_number', 'tripNumber']),
    );
  }
}

/// One page of notifications plus the unread counter.
class NotificationPage {
  const NotificationPage({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;
}
