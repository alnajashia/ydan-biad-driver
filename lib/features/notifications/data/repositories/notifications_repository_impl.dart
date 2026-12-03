import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_data_source.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._remote);

  final NotificationsRemoteDataSource _remote;

  @override
  Future<Result<NotificationPage>> notifications({int page = 1}) =>
      _guard(() => _remote.notifications(page: page));

  @override
  Future<Result<void>> markRead(int id) => _guard(() => _remote.markRead(id));

  @override
  Future<Result<void>> markAllRead() => _guard(() => _remote.markAllRead());

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}
