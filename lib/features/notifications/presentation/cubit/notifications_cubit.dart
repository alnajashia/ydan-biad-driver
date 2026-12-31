import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';

part 'notifications_state.dart';

/// The driver's notifications. Entering the screen marks
/// everything read automatically (customer design, Ahmed
/// 2026-12-30): no manual mark-read button anywhere.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsLoading());

  final NotificationsRepository _repository;

  // Double-submit guards: one in-flight load/refresh, mark-read per
  // notification, and mark-all at a time.
  bool _loading = false;
  bool _markingAll = false;
  final Set<int> _markingRead = {};

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    emit(const NotificationsLoading());
    final result = await _repository.notifications();
    _loading = false;
    result.fold(
      (failure) => emit(NotificationsError(failure.message)),
      (page) => emit(
        NotificationsLoaded(items: page.items, unreadCount: page.unreadCount),
      ),
    );
    await _markAllReadAutomatically();
  }

  /// After a successful load/refresh, everything read is
  /// marked read on the server. If that call fails the rows
  /// stay honestly unread and the next entry retries.
  Future<void> _markAllReadAutomatically() async {
    final current = state;
    if (current is NotificationsLoaded && current.unreadCount > 0) {
      await markAllRead();
    }
  }

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    final result = await _repository.notifications();
    _loading = false;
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
    await _markAllReadAutomatically();
  }

  Future<void> markRead(int id) async {
    final current = state;
    if (current is! NotificationsLoaded) return;
    if (_markingAll || !_markingRead.add(id)) return;
    final matches = current.items.where((n) => n.id == id);
    final target = matches.isEmpty ? null : matches.first;
    if (target == null || target.isRead) {
      _markingRead.remove(id);
      return;
    }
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
    final result = await _repository.markRead(id);
    _markingRead.remove(id);
    // Re-enable on error: roll the optimistic flip back so the user
    // can retry marking it read.
    if (!result.isSuccess && state is NotificationsLoaded) {
      final now = state as NotificationsLoaded;
      emit(
        NotificationsLoaded(
          items: [
            for (final n in now.items)
              n.id == id ? n.copyWith(isRead: false) : n,
          ],
          unreadCount: now.unreadCount + 1,
        ),
      );
    }
  }

  Future<void> markAllRead() async {
    final current = state;
    if (current is! NotificationsLoaded) return;
    if (_markingAll || current.unreadCount == 0) return;
    _markingAll = true;
    emit(
      NotificationsLoaded(
        items: [for (final n in current.items) n.copyWith(isRead: true)],
        unreadCount: 0,
      ),
    );
    final result = await _repository.markAllRead();
    _markingAll = false;
    // Re-enable on error: restore the pre-action list so mark-all
    // (and each row) can be retried.
    if (!result.isSuccess) emit(current);
  }
}
