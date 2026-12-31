import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/copyable_code_row.dart';
import '../../domain/entities/app_notification.dart';
import '../cubit/notifications_cubit.dart';

/// «الإشعارات» in the customer app's design (Ahmed,
/// 2026-12-31): entering marks everything read automatically
/// (no mark-all button, no per-row check, no unread filter),
/// one controls row — search with the period filter inside
/// it, refresh circle at the left — and cards with a circular
/// brand icon. A trip code carries only a copy icon beside
/// it, never a card/banner or an arrow.
enum _NotifFilter { all, lastDay, lastWeek, lastMonth }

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
  _NotifFilter _filter = _NotifFilter.all;

  Future<void> _pickFilter() async {
    const options = <(_NotifFilter, String)>[
      (_NotifFilter.all, 'الكل'),
      (_NotifFilter.lastDay, 'آخر يوم'),
      (_NotifFilter.lastWeek, 'آخر أسبوع'),
      (_NotifFilter.lastMonth, 'آخر شهر'),
    ];
    final picked = await showModalBottomSheet<_NotifFilter>(
      context: context,
      elevation: 0,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تصفية الإشعارات',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (value, label) in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    trailing: _filter == value
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _filter = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const AppScreenHeader(title: 'الإشعارات'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Column(
            children: [
              // One controls row: search on the right with the
              // filter inside it, refresh circle on the left.
              // No mark-read button: entering marks all read.
              Row(
                children: [
                  Expanded(
                    child: AppSearchField(
                      hintText: 'ابحث في الإشعارات...',
                      onChanged: (value) =>
                          setState(() => _query = value.trim()),
                      onFilter: _pickFilter,
                      filterActive: _filter != _NotifFilter.all,
                      filterTooltip: 'تصفية الإشعارات',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.refresh, size: 21),
                      tooltip: 'تحديث',
                      padding: EdgeInsets.zero,
                      onPressed: () =>
                          context.read<NotificationsCubit>().refresh(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Expanded(
                child: BlocBuilder<NotificationsCubit, NotificationsState>(
                  builder: (context, state) {
                    return switch (state) {
                      NotificationsLoading() => const AppLoading(),
                      NotificationsError(:final message) => AppErrorView(
                        message: message,
                        onRetry: () =>
                            context.read<NotificationsCubit>().load(),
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
      ),
    );
  }

  Widget _buildList(BuildContext context, List<AppNotification> items) {
    final now = DateTime.now();
    bool inPeriod(AppNotification n) => switch (_filter) {
      _NotifFilter.all => true,
      _NotifFilter.lastDay =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 1))),
      _NotifFilter.lastWeek =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 7))),
      _NotifFilter.lastMonth =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 30))),
    };
    final visible = items
        .where(
          (n) =>
              inPeriod(n) &&
              (_query.isEmpty ||
                  n.title.contains(_query) ||
                  n.body.contains(_query)),
        )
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
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint(theme.brightness),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.move_to_inbox_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ErrorMessages.plainWording(n.title),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _BodyWithCopyIcon(notification: n),
                    if (n.displayTripNumber != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'رحلة ${n.displayTripNumber}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    // A structured trip code that is not already
                    // in the body: a plain row, copy icon only.
                    if (n.tripOtp != null && !n.body.contains(n.tripOtp!)) ...[
                      const SizedBox(height: AppSpacing.sm),
                      KeyedSubtree(
                        key: const ValueKey('trip-otp-chip'),
                        child: CopyableCodeRow(
                          label: 'رمز الرحلة',
                          code: n.tripOtp!,
                        ),
                      ),
                    ],
                    if (n.createdAt != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _relativeTime(n.createdAt!),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Notification body with only a copy icon beside the trip
/// code (customer design) — no extra card or row under it.
class _BodyWithCopyIcon extends StatelessWidget {
  const _BodyWithCopyIcon({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium;
    final body = ErrorMessages.plainWording(notification.body);
    final code = notification.tripOtp;
    if (code == null || !body.contains(code)) {
      return Text(body, style: style);
    }
    final idx = body.indexOf(code);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: body.substring(0, idx + code.length)),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: KeyedSubtree(
              key: const ValueKey('trip-otp-chip'),
              child: CopyCodeIcon(code: code),
            ),
          ),
          TextSpan(text: body.substring(idx + code.length)),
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
