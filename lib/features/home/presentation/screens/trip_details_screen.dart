import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/driver_trip.dart';
import '../widgets/home_chrome.dart';
import 'shipment_verification_screen.dart';

/// «تفاصيل الرحلة» — one big card with the trip rows and the
/// بدء / رجوع actions at its bottom, as in the design.
/// Pushed screen: no bottom navigation.
class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({super.key, this.trip = DriverTrip.details});

  final DriverTrip trip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: homeAppBar(context, 'تفاصيل الرحلة'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: HomeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      size: 24,
                      color: theme.colorScheme.onSurface,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'تفاصيل الرحلة',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(label: 'المصدر', value: trip.fromCity),
                _DetailRow(label: 'الوجهة', value: trip.toCity),
                _DetailRow(label: 'عدد الشحنات', value: trip.shipmentsText),
                if (trip.driverName != null)
                  _DetailRow(label: 'السائق', value: trip.driverName!),
                _DetailRow(label: 'رقم الرحلة', value: trip.displayCode),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'بدء',
                        height: 48,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ShipmentVerificationScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton.secondary(
                        label: 'رجوع',
                        height: 48,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
