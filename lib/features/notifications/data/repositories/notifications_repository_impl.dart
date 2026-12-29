import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failure.dart';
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
  // Mutations are online-only: offline «غير متصل بالإنترنت»,
  // never queued or replayed.
  Future<Result<void>> markRead(int id) =>
      _mutation(() => _remote.markRead(id));

  @override
  Future<Result<void>> markAllRead() => _mutation(() => _remote.markAllRead());

  Future<Result<T>> _mutation<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      if (e is NoInternetException || e is RequestTimeoutException) {
        return const ResultFailure(NetworkFailure('غير متصل بالإنترنت'));
      }
      return ResultFailure(mapExceptionToFailure(e));
    }
  }

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return ResultFailure(mapExceptionToFailure(e));
    }
  }
}
