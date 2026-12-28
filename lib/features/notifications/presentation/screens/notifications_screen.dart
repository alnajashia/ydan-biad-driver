import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../home/presentation/widgets/home_chrome.dart';
import '../../domain/entities/app_notification.dart';
import '../cubit/notifications_cubit.dart';

/// «الإشعارات» — the driver's notifications from GET /notifications,
/// with the design's search box, mark-one-read on tap and a
/// mark-all-read action. Pushed screen (from the home bell).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.cubit});

  /// Injectable for tests; defaults to the DI-registered cubit.
  final NotificationsCubit? cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => cubit ?? sl<NotificationsCubit>()
        ..load(),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث',
            onPressed: () => context.read<NotificationsCubit>().refresh(),
          ),
          BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, state) {
              final hasUnread =
                  state is NotificationsLoaded && state.unreadCount > 0;
              return TextButton.icon(
                onPressed: hasUnread
                    ? () => context.read<NotificationsCubit>().markAllRead()
                    : null,
                icon: const Icon(Icons.done_all),
                label: const Text('تحديد الكل كمقروء'),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: TextField(
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: const InputDecoration(
                  hintText: 'بحث في الإشعارات',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: BlocBuilder<NotificationsCubit, NotificationsState>(
                builder: (context, state) {
                  return switch (state) {
                    NotificationsLoading() => const AppLoading(),
                    NotificationsError(:final message) => AppErrorView(
                      message: message,
                      onRetry: () => context.read<NotificationsCubit>().load(),
                    ),
                    NotificationsLoaded(:final items) => _buildList(
                      context,
                      items,
                    ),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<AppNotification> items) {
    final visible = _query.isEmpty
        ? items
        : items
              .where((n) => n.title.contains(_query) || n.body.contains(_query))
              .toList();
    return RefreshIndicator(
      onRefresh: () => context.read<NotificationsCubit>().refresh(),
      child: visible.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 120),
                AppEmptyView(
                  icon: Icons.notifications_none_outlined,
                  message: items.isEmpty
                      ? 'لا توجد إشعارات بعد'
                      : 'لا توجد نتائج مطابقة لبحثك',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: visible.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) =>
                  _NotificationCard(notification: visible[index]),
            ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = notification;
    return HomeCard(
      onTap: n.isRead
          ? null
          : () => context.read<NotificationsCubit>().markRead(n.id),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: n.isRead
                  ? theme.colorScheme.surfaceContainerLow
                  : AppColors.primaryLight,
              borderRadius: AppRadius.borderMd,
            ),
            child: Icon(
              Icons.notifications_outlined,
              color: n.isRead
                  ? theme.colorScheme.onSurfaceVariant
                  : AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        n.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: n.isRead
                              ? FontWeight.w700
                              : FontWeight.w800,
                        ),
                      ),
                    ),
                    if (!n.isRead)
                      Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(n.body, style: theme.textTheme.bodyMedium),
                // The depart notification carries the trip OTP
                // («رمز الرحلة: 482916») — surface it so the driver
                // can re-read the code here if the local copy is gone.
                if (n.tripOtp != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    key: const ValueKey('trip-otp-chip'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppRadius.borderMd,
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'رمز الرحلة: '),
                          TextSpan(
                            text: n.tripOtp!,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (n.createdAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _relativeTime(n.createdAt!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!n.isRead)
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'تعليم كمقروء',
              color: AppColors.primary,
              visualDensity: VisualDensity.compact,
              onPressed: () =>
                  context.read<NotificationsCubit>().markRead(n.id),
            ),
        ],
      ),
    );
  }
}

/// «قبل 10 دقائق» / «قبل ساعتين» / «أمس» / a plain date after that.
String _relativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) {
    return 'قبل ${Formatters.arabicCount(diff.inMinutes, one: 'دقيقة واحدة', two: 'دقيقتين', plural: 'دقائق', many: 'دقيقة')}';
  }
  if (diff.inHours < 24) {
    return 'قبل ${Formatters.arabicCount(diff.inHours, one: 'ساعة واحدة', two: 'ساعتين', plural: 'ساعات', many: 'ساعة')}';
  }
  if (diff.inDays == 1) return 'أمس';
  if (diff.inDays < 30) {
    return 'قبل ${Formatters.arabicCount(diff.inDays, one: 'يوم واحد', two: 'يومين', plural: 'أيام', many: 'يوم')}';
  }
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)}/${time.year}';
}
