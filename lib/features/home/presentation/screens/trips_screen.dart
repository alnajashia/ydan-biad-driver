import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trips_cubit.dart';
import '../widgets/home_chrome.dart';

/// «سجل الرحلات» — the driver's trips from GET /driver/trips,
/// filterable by status: the active/upcoming trips first, then
/// the completed history, as in the approved design.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, required this.onOpenTripDetails});

  final ValueChanged<DriverTrip> onOpenTripDetails;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppScreenHeader(
        title: 'سجل الرحلات',
        showBack: false,
        decorativeIcon: Icons.route_outlined,
      ),
      body: SafeArea(
        child: BlocBuilder<TripsCubit, TripsState>(
          builder: (context, state) {
            return switch (state) {
              TripsLoading() => const AppLoading(),
              TripsError(:final message) => AppErrorView(
                message: message,
                onRetry: () => context.read<TripsCubit>().load(),
              ),
              TripsLoaded() => _buildContent(context, state),
            };
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, TripsLoaded state) {
    final theme = Theme.of(context);
    final visible = state.visibleTrips;
    final active = visible
        .where(
          (trip) =>
              trip.status == TripStatus.scheduled ||
              trip.status == TripStatus.inProgress ||
              trip.status == TripStatus.onHold,
        )
        .toList();
    final completed = visible
        .where((trip) => trip.status == TripStatus.completed)
        .toList();
    final cancelled = visible
        .where((trip) => trip.status == TripStatus.cancelled)
        .toList();

    return RefreshIndicator(
      onRefresh: () => context.read<TripsCubit>().refresh(),
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        children: [
          if (state.staleAt != null) ...[
            StaleNotice(fetchedAt: state.staleAt),
            const SizedBox(height: AppSpacing.md),
          ],
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'ابحث برقم الرحلة أو الفرع أو رقم الشحنة',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: state.query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'مسح البحث',
                      onPressed: () {
                        _searchCtrl.clear();
                        context.read<TripsCubit>().setQuery('');
                      },
                    ),
            ),
            onChanged: (v) => context.read<TripsCubit>().setQuery(v),
          ),
          const SizedBox(height: AppSpacing.md),
          _FilterChips(
            selected: state.filter,
            counts: {
              for (final status in <TripStatus?>[null, ...TripStatus.values])
                status: state.countFor(status),
            },
            onSelected: (status) =>
                context.read<TripsCubit>().setFilter(status),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: AppEmptyView(
                icon: Icons.route_outlined,
                message: state.query.trim().isEmpty
                    ? 'لا توجد رحلات مطابقة'
                    : 'لا توجد نتائج مطابقة لبحثك',
              ),
            )
          else ...[
            if (active.isNotEmpty) ...[
              Text(
                'الرحلة النشطة / القادمة',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final trip in active) ...[
                _ActiveTripCard(
                  trip: trip,
                  fromName: state.branches.nameOf(
                    trip.sourceBranchId,
                    fallback: trip.sourceBranchName,
                  ),
                  toName: state.branches.nameOf(
                    trip.destinationBranchId,
                    fallback: trip.destinationBranchName,
                  ),
                  sameCity: state.branches.sameCity(
                    trip.sourceBranchId,
                    trip.destinationBranchId,
                  ),
                  onTap: () => widget.onOpenTripDetails(trip),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
            if (completed.isNotEmpty) ...[
              Text(
                'رحلات سابقة (منجزة)',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              HomeCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < completed.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _CompletedTripRow(
                        trip: completed[i],
                        fromName: state.branches.nameOf(
                          completed[i].sourceBranchId,
                          fallback: completed[i].sourceBranchName,
                        ),
                        toName: state.branches.nameOf(
                          completed[i].destinationBranchId,
                          fallback: completed[i].destinationBranchName,
                        ),
                        onTap: () => widget.onOpenTripDetails(completed[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (cancelled.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              Text(
                'رحلات ملغاة',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              HomeCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < cancelled.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _CompletedTripRow(
                        trip: cancelled[i],
                        fromName: state.branches.nameOf(
                          cancelled[i].sourceBranchId,
                          fallback: cancelled[i].sourceBranchName,
                        ),
                        toName: state.branches.nameOf(
                          cancelled[i].destinationBranchId,
                          fallback: cancelled[i].destinationBranchName,
                        ),
                        onTap: () => widget.onOpenTripDetails(cancelled[i]),
                        chipLabel: 'ملغاة',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  final TripStatus? selected;
  final Map<TripStatus?, int> counts;
  final ValueChanged<TripStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(null, 'الكل (${counts[null] ?? 0})'),
          for (final status in TripStatus.values)
            _chip(status, '${status.label} (${counts[status] ?? 0})'),
        ],
      ),
    );
  }

  Widget _chip(TripStatus? status, String label) {
    final isSelected = selected == status;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(status),
        selectedColor: AppColors.primaryLight,
        labelStyle: TextStyle(
          color: isSelected ? AppColors.primary : null,
          fontWeight: isSelected ? FontWeight.w700 : null,
        ),
      ),
    );
  }
}

class _ActiveTripCard extends StatelessWidget {
  const _ActiveTripCard({
    required this.trip,
    required this.fromName,
    required this.toName,
    required this.onTap,
    this.sameCity = false,
  });

  final DriverTrip trip;
  final String fromName;
  final String toName;
  final VoidCallback onTap;

  /// Both branches in one city — a same-city transfer trip.
  final bool sameCity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      onTap: onTap,
      borderColor: AppColors.secondary,
      borderWidth: 1.5,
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
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusChip(label: trip.status.label),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          RouteRow(fromCity: fromName, toCity: toName),
          if (sameCity) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'نقل بين فرعين داخل نفس المدينة',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    InfoBox(label: 'الشحنات', value: trip.shipmentsText),
                    const SizedBox(height: AppSpacing.sm),
                    InfoBox(label: 'إجمالي الوزن', value: trip.weightLabel),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: InfoBox(label: 'الحالة', value: trip.status.label),
              ),
            ],
          ),
          if (trip.code != null) ...[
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

class _CompletedTripRow extends StatelessWidget {
  const _CompletedTripRow({
    required this.trip,
    required this.fromName,
    required this.toName,
    required this.onTap,
    this.chipLabel = 'منجزة',
  });

  final DriverTrip trip;
  final String fromName;
  final String toName;
  final VoidCallback onTap;
  final String chipLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          fromName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Directionality(
                        textDirection: TextDirection.ltr,
                        child: Icon(
                          Icons.arrow_back,
                          color: AppColors.primary,
                          size: 15,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          toName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'رحلة ${trip.displayCode} • ${_dateLabel(trip)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  // Done/cancelled history carries the same real
                  // shipment count + weight as active trips
                  // («لم يوزن بعد» when it was never weighed).
                  Text(
                    '${trip.shipmentsText} • الوزن: ${trip.weightLabel}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            StatusChip(
              label: chipLabel,
              icon: chipLabel == 'منجزة' ? Icons.check : null,
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DriverTrip trip) {
    final date = trip.arrivedAt ?? trip.createdAt;
    if (date == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return 'اليوم';
    if (day == today.subtract(const Duration(days: 1))) return 'أمس';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }
}
