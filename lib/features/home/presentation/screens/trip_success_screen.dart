import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/driver_trip.dart';
import '../widgets/home_chrome.dart';

/// Full-screen success for a completed handover, from the designs
/// (استلام الشحنة / تسليم الشحنة): big check, message, a totals
/// card (total weight / shipments count) and «إنهاء».
class TripSuccessScreen extends StatelessWidget {
  const TripSuccessScreen({super.key, required this.trip, required this.kind});

  final DriverTrip trip;
  final TripSuccessKind kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppColors.white,
                  size: 52,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                kind.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                kind.subtitle(trip),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.xxl),
              HomeCard(
                child: Row(
                  children: [
                    Expanded(
                      child: _TotalBox(
                        label: 'الوزن الإجمالي',
                        value: trip.weightText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _TotalBox(
                        label: 'عدد الشحنات',
                        value: '${trip.shipmentsCount}',
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              AppButton(
                label: 'إنهاء',
                height: 52,
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalBox extends StatelessWidget {
  const _TotalBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(label, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// Which handover a [TripSuccessScreen] celebrates.
enum TripSuccessKind {
  /// After POST /trips/{id}/depart — shipments received from the
  /// warehouse keeper and the trip started.
  departed,

  /// After POST /trips/{id}/arrive — shipments handed over to the
  /// destination branch's warehouse keeper.
  arrived;

  String get title => switch (this) {
    TripSuccessKind.departed => 'بدأت الرحلة بنجاح',
    TripSuccessKind.arrived => 'اكتملت الرحلة بنجاح',
  };

  String subtitle(DriverTrip trip) => switch (this) {
    TripSuccessKind.departed =>
      'تم استلام ${trip.shipmentsCount} شحنة من أمين المخزن، '
          'والرحلة ${trip.tripNumber} في الطريق الآن.',
    TripSuccessKind.arrived =>
      'تم تسليم ${trip.shipmentsCount} شحنة لأمين مخزن فرع الوجهة بنجاح.',
  };
}
