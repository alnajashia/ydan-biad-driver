import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/driver_trip.dart';
import '../widgets/home_chrome.dart';

/// «سجل الرحلات» — the active/upcoming trip card over the list of
/// completed trips, 1:1 from the approved design.
class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key, required this.onOpenTripDetails});

  final VoidCallback onOpenTripDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = DriverTrip.active;

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الرحلات'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          children: [
            Text(
              'الرحلة النشطة / القادمة',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeCard(
              onTap: onOpenTripDetails,
              borderColor: AppColors.secondary,
              borderWidth: 1.5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'رحلة ${active.displayCode}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      const StatusChip(label: 'تبدأ قريباً'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  RouteRow(
                    fromCity: active.fromCity,
                    toCity: active.toCity,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            InfoBox(
                              label: 'الشحنات',
                              value: active.shipmentsText,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            InfoBox(
                              label: 'إجمالي الوزن',
                              value: active.weightText,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: InfoBox(
                          label: 'السيارة',
                          value: active.vehicleName ?? '',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'رحلات سابقة (مكتملة)',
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
                  for (var i = 0; i < DriverTrip.completed.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _CompletedTripRow(trip: DriverTrip.completed[i]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedTripRow extends StatelessWidget {
  const _CompletedTripRow({required this.trip});

  final DriverTrip trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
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
                    Text(
                      trip.fromCity,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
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
                    Text(
                      trip.toCity,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'رحلة ${trip.displayCode} • ${trip.dateLabel ?? ''}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const StatusChip(label: 'مكتملة', icon: Icons.check),
        ],
      ),
    );
  }
}
