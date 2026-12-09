import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trip_details_cubit.dart';
import '../widgets/home_chrome.dart';
import 'shipment_verification_screen.dart';
import 'trip_success_screen.dart';

/// «تفاصيل الرحلة» — loads one of the driver's trips from
/// GET /driver/trips/{id}: route, vehicle, computed totals and the
/// assigned shipments, with the lifecycle actions the state
/// allows (بدء الرحلة for scheduled, إنهاء الرحلة for in-progress).
/// Pushed screen: no bottom navigation.
class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({
    super.key,
    required this.tripId,
    this.cubit,
    this.onTripChanged,
  });

  final int tripId;

  /// Injectable for tests; defaults to the DI-registered cubit.
  final TripDetailsCubit? cubit;

  /// Called after a successful depart/arrive so the shell can
  /// refresh its trip lists.
  final VoidCallback? onTripChanged;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          cubit ?? sl<TripDetailsCubit>(param1: tripId)..load(),
      child: _TripDetailsView(onTripChanged: onTripChanged),
    );
  }
}

class _TripDetailsView extends StatelessWidget {
  const _TripDetailsView({this.onTripChanged});

  final VoidCallback? onTripChanged;

  Future<void> _startVerification(BuildContext context, DriverTrip trip) async {
    final departed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ShipmentVerificationScreen(tripId: trip.id),
      ),
    );
    if (departed == true && context.mounted) {
      // The trip departed from the verification flow — show the
      // handover success and refresh the shell's trip lists.
      onTripChanged?.call();
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TripSuccessScreen(
            trip: trip,
            kind: TripSuccessKind.departed,
          ),
        ),
      );
    }
  }

  Future<void> _confirmArrive(BuildContext context, DriverTrip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إنهاء الرحلة'),
        content: Text(
          'وصلت إلى فرع الوجهة؟ إنهاء الرحلة ${trip.tripNumber} '
          'سيحوّل شحناتها إلى «وصلت إلى فرع الوجهة».',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد الوصول'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<TripDetailsCubit>().arrive();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: homeAppBar(context, 'تفاصيل الرحلة'),
      body: BlocConsumer<TripDetailsCubit, TripDetailsState>(
        listenWhen: (previous, current) =>
            current is TripDetailsLoaded &&
            current.completedAction == TripAction.arrive,
        listener: (context, state) {
          if (state is! TripDetailsLoaded) return;
          onTripChanged?.call();
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => TripSuccessScreen(
                trip: state.trip,
                kind: TripSuccessKind.arrived,
              ),
            ),
          );
        },
        builder: (context, state) {
          return switch (state) {
            TripDetailsLoading() => const AppLoading(),
            TripDetailsError(:final message) => AppErrorView(
              message: message,
              onRetry: () => context.read<TripDetailsCubit>().load(),
            ),
            TripDetailsLoaded() => _buildDetails(context, state),
          };
        },
      ),
    );
  }

  Widget _buildDetails(BuildContext context, TripDetailsLoaded state) {
    final theme = Theme.of(context);
    final trip = state.trip;
    final shipments = trip.shipments ?? const <TripShipment>[];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        children: [
          HomeCard(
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
                    Expanded(
                      child: Text(
                        'تفاصيل الرحلة',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusChip(label: trip.status.label),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(
                  label: 'المصدر',
                  value: state.branches.nameOf(trip.sourceBranchId),
                ),
                _DetailRow(
                  label: 'الوجهة',
                  value: state.branches.nameOf(trip.destinationBranchId),
                ),
                _DetailRow(label: 'عدد الشحنات', value: trip.shipmentsText),
                _DetailRow(label: 'إجمالي الوزن', value: trip.weightText),
                if (trip.vehicleId != null)
                  _DetailRow(
                    label: 'رقم المركبة',
                    value: '#${trip.vehicleId}',
                  ),
                _DetailRow(label: 'رقم الرحلة', value: '#${trip.displayCode}'),
                if (trip.departedAt != null)
                  _DetailRow(
                    label: 'وقت المغادرة',
                    value: _formatDateTime(trip.departedAt!),
                  ),
                if (trip.arrivedAt != null)
                  _DetailRow(
                    label: 'وقت الوصول',
                    value: _formatDateTime(trip.arrivedAt!),
                  ),
                if (trip.notes != null && trip.notes!.isNotEmpty)
                  _DetailRow(label: 'ملاحظات', value: trip.notes!),
              ],
            ),
          ),
          if (shipments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle('شحنات الرحلة'),
            const SizedBox(height: AppSpacing.md),
            HomeCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < shipments.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _ShipmentRow(shipment: shipments[i]),
                  ],
                ],
              ),
            ),
          ],
          if (state.actionError != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: AppRadius.borderMd,
              ),
              child: Text(
                state.actionError!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (trip.isScheduled)
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'بدء',
                    height: 48,
                    isLoading: state.submitting,
                    onPressed: state.submitting
                        ? null
                        : () => _startVerification(context, trip),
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
            )
          else if (trip.isInProgress)
            Column(
              children: [
                AppButton.turquoise(
                  label: 'إنهاء الرحلة / الوصول',
                  height: 48,
                  isLoading: state.submitting,
                  onPressed: state.submitting
                      ? null
                      : () => _confirmArrive(context, trip),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton.secondary(
                  label: 'رجوع',
                  height: 48,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            )
          else
            AppButton.secondary(
              label: 'رجوع',
              height: 48,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShipmentRow extends StatelessWidget {
  const _ShipmentRow({required this.shipment});

  final TripShipment shipment;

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
          Icon(
            Icons.inventory_2_outlined,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              shipment.trackingNumber,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(shipment.weightText, style: theme.textTheme.bodyMedium),
          if (shipment.status != null) ...[
            const SizedBox(width: AppSpacing.sm),
            StatusChip(label: shipment.status!.label),
          ],
        ],
      ),
    );
  }
}

String _formatDateTime(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)}/${time.year} '
      '${two(time.hour)}:${two(time.minute)}';
}
