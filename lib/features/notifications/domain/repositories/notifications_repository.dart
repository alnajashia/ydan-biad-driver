import '../../../../core/utils/result.dart';
import '../entities/app_notification.dart';

/// The notifications contract the presentation layer depends on.
abstract interface class NotificationsRepository {
  Future<Result<NotificationPage>> notifications({int page = 1});
  Future<Result<void>> markRead(int id);
  Future<Result<void>> markAllRead();
}
