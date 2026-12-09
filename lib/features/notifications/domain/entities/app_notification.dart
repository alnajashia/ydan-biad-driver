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
  });

  final int id;
  final int? shipmentId;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;

  /// The trip OTP carried by this notification, when it is one.
  /// The depart notification's body reads «رمز الرحلة: 482916. …» —
  /// the same code the depart response returns, so the driver can
  /// re-read it here if the local copy is gone. `null` for every
  /// other notification (and for bodies without a 6-digit code).
  String? get tripOtp {
    final match = RegExp(r'رمز الرحلة:\s*(\d{6})').firstMatch(body);
    return match?.group(1);
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    isRead: isRead ?? this.isRead,
    shipmentId: shipmentId,
    createdAt: createdAt,
  );

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: (json['id'] as num?)?.toInt() ?? 0,
      shipmentId: (json['shipment_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      isRead: json['is_read'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

/// One page of notifications plus the unread counter.
class NotificationPage {
  const NotificationPage({required this.items, required this.unreadCount});

  final List<AppNotification> items;
  final int unreadCount;
}
