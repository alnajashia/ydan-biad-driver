import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';

part 'notifications_state.dart';

/// The driver's notifications: list, mark-one-read, mark-all-read.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsLoading());

  final NotificationsRepository _repository;

  Future<void> load() async {
    emit(const NotificationsLoading());
    final result = await _repository.notifications();
    result.fold(
      (failure) => emit(NotificationsError(failure.message)),
      (page) => emit(
        NotificationsLoaded(items: page.items, unreadCount: page.unreadCount),
      ),
    );
  }

  Future<void> refresh() async {
    final result = await _repository.notifications();
    result.fold(
      (failure) {
        if (state is! NotificationsLoaded) {
          emit(NotificationsError(failure.message));
        }
      },
      (page) => emit(
        NotificationsLoaded(items: page.items, unreadCount: page.unreadCount),
      ),
    );
  }

  Future<void> markRead(int id) async {
    final current = state;
    if (current is! NotificationsLoaded) return;
    // Optimistic: flip the row first, then tell the server.
    emit(
      NotificationsLoaded(
        items: [
          for (final n in current.items)
            n.id == id ? n.copyWith(isRead: true) : n,
        ],
        unreadCount: current.unreadCount > 0
            ? current.unreadCount - 1
            : current.unreadCount,
      ),
    );
    await _repository.markRead(id);
  }

  Future<void> markAllRead() async {
    final current = state;
    if (current is! NotificationsLoaded) return;
    emit(
      NotificationsLoaded(
        items: [for (final n in current.items) n.copyWith(isRead: true)],
        unreadCount: 0,
      ),
    );
    await _repository.markAllRead();
  }
}
