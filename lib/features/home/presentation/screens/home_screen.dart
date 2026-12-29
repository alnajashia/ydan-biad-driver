import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/info_icon_button.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trips_cubit.dart';
import '../widgets/home_chrome.dart';

/// «الرئيسية» — greeting, availability toggle, week summary and
/// the next trip card. The greeting comes from the auth session;
/// the summary and the next trip come from GET /driver/trips.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenTripDetails});

  final ValueChanged<DriverTrip> onOpenTripDetails;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Local-only preference: the backend has no availability
  // endpoint, so this switch never leaves the device.
  bool _available = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthCubit>().currentUser;

    return Scaffold(
      appBar: AppScreenHeader(
        title: 'الرئيسية',
        showBack: false,
        actions: [
          Tooltip(
            message: 'الإشعارات',
            child: InkWell(
              borderRadius: AppRadius.borderMd,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Icon(
                  Icons.notifications_none,
                  color: theme.colorScheme.onSurface,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => context.read<TripsCubit>().refresh(),
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            children: [
              // Greeting row — peach avatar + name/role.
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مرحباً ${user?.firstName ?? ''}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text('سائق وناقل', style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Availability card with the functional turquoise switch.
              HomeCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: _available
                                      ? AppColors.secondary
                                      : AppColors.textHint,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  _available
                                      ? 'متاح للعمل'
                                      : 'غير متاح للعمل',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const InfoIconButton(
                      title: 'متاح للعمل',
                      body:
                          'عند تشغيل الإتاحة تصلك الرحلات الجديدة. '
                          'عند إيقافها لن تصل إليك رحلات جديدة.',
                    ),
                    Switch(
                      value: _available,
                      onChanged: (value) => setState(() => _available = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              BlocBuilder<TripsCubit, TripsState>(
                builder: (context, state) {
                  return switch (state) {
                    TripsLoading() => const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                      child: AppLoading(),
                    ),
                    TripsError(:final message) => AppErrorView(
                      message: message,
                      onRetry: () => context.read<TripsCubit>().load(),
                    ),
                    TripsLoaded() => _buildSummary(context, state),
                  };
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, TripsLoaded state) {
    final next = state.nextTrip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.staleAt != null) ...[
          StaleNotice(fetchedAt: state.staleAt),
          const SizedBox(height: AppSpacing.lg),
        ],
        const SectionTitle('ملخص الاسبوع'),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.local_shipping_outlined,
                label: 'رحلات الاسبوع',
                value: '${state.weekTripsCount}',
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _StatCard(
                icon: Icons.check,
                label: 'منجزة',
                value: '${state.weekCompletedCount}',
                valueColor: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        const SectionTitle('الرحلة القادمة'),
        const SizedBox(height: AppSpacing.md),
        if (next == null)
          const HomeCard(
            child: AppEmptyView(
              icon: Icons.route_outlined,
              message: 'لا توجد رحلة قادمة حالياً',
            ),
          )
        else
          _NextTripCard(
            trip: next,
            fromName: state.branches.nameOf(
              next.sourceBranchId,
              fallback: next.sourceBranchName,
            ),
            toName: state.branches.nameOf(
              next.destinationBranchId,
              fallback: next.destinationBranchName,
            ),
            onTap: () => widget.onOpenTripDetails(next),
          ),
        const SizedBox(height: AppSpacing.xxl),
        const SectionTitle('مهامي'),
        const SizedBox(height: AppSpacing.md),
        if (state.orderedTasks.isEmpty)
          const HomeCard(
            child: AppEmptyView(
              icon: Icons.assignment_outlined,
              message: 'لا توجد مهام بعد',
            ),
          )
        else
          for (final task in state.orderedTasks) ...[
            _TaskRow(
              trip: task,
              fromName: state.branches.nameOf(
                task.sourceBranchId,
                fallback: task.sourceBranchName,
              ),
              toName: state.branches.nameOf(
                task.destinationBranchId,
                fallback: task.destinationBranchName,
              ),
              onTap: () => widget.onOpenTripDetails(task),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

/// One row of the home «مهامي» list, fed by GET /driver/trips:
/// the trip number, its route and status, plus the shipment count.
/// Active trips sort first (see [TripsLoaded.orderedTasks]).
class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.trip,
    required this.fromName,
    required this.toName,
    required this.onTap,
  });

  final DriverTrip trip;
  final String fromName;
  final String toName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  trip.displayCode,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusChip(label: trip.status.label),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          RouteRow(fromCity: fromName, toCity: toName),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'عدد الشحنات: ${trip.shipmentsText} • الوزن: ${trip.weightLabel}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (trip.code != null && trip.checkStage != null) ...[
            const SizedBox(height: AppSpacing.md),
            TripCodeBanner(code: trip.code!, compact: true),
          ],
          if (trip.checkStage != null &&
              trip.driverCheckedAt(trip.checkStage!)) ...[
            const SizedBox(height: AppSpacing.sm),
            const StatusChip(label: 'تم فحص الشحنات', icon: Icons.check),
          ],
        ],
      ),
    );
  }
}

class _NextTripCard extends StatelessWidget {
  const _NextTripCard({
    required this.trip,
    required this.fromName,
    required this.toName,
    required this.onTap,
  });

  final DriverTrip trip;
  final String fromName;
  final String toName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'رحلة ${trip.displayCode}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              StatusChip(
                label: trip.isInProgress
                    ? 'رحلة قيد الإنجاز'
                    : trip.isOnHold
                    ? 'رحلة معلقة'
                    : 'رحلة لم تُنجز بعد',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          RouteRow(fromCity: fromName, toCity: toName),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: AppRadius.borderMd,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _LabelValue(
                    label: 'عدد الشحنات:',
                    value: trip.shipmentsText,
                  ),
                ),
                Expanded(
                  child: _LabelValue(label: 'الوزن:', value: trip.weightLabel),
                ),
              ],
            ),
          ),
          if (trip.code != null) ...[
            const SizedBox(height: AppSpacing.md),
            TripCodeBanner(code: trip.code!),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: theme.colorScheme.onSurface),
          const SizedBox(height: AppSpacing.sm),
          Text(label, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelValue extends StatelessWidget {
  const _LabelValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
