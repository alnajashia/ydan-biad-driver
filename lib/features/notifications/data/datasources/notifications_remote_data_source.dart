import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/error_model.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/app_notification.dart';

/// Talks to the shared notification endpoints (POST for the read
/// markers — see [ApiEndpoints]).
class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._client);
  final ApiClient _client;

  Future<NotificationPage> notifications({int page = 1}) async {
    final response = await _client.get(
      ApiEndpoints.notifications,
      queryParameters: {'page': page},
    );
    final map = _asMap(response);
    final rawItems = map['data'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (e) => AppNotification.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <AppNotification>[];
    return NotificationPage(
      items: items,
      unreadCount: (map['unread_count'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> markRead(int id) async {
    await _client.post(ApiEndpoints.notificationRead(id));
  }

  Future<void> markAllRead() async {
    await _client.post(ApiEndpoints.notificationsReadAll);
  }

  Map<String, dynamic> _asMap(Object? response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ServerException(
      const ErrorModel(statusCode: 0, message: 'Malformed server response'),
    );
  }
}
