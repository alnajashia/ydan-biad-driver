import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trip_details_cubit.dart';
import '../widgets/hold_reason_dialog.dart';
import '../widgets/home_chrome.dart';
import 'shipment_verification_screen.dart';

/// «تفاصيل الرحلة» — loads one of the driver's trips from
/// GET /driver/trips/{id}: route, vehicle, computed totals, the
/// assigned shipments, and the ONE trip code prominent for both
/// warehouse keepers. The driver checks the shipments and presses
/// «تم» (sent to the server as `driver_checked`); the source
/// keeper then departs the trip and the destination keeper
/// receives it — the driver never transitions it himself.
/// Pushed screen: no bottom navigation.
class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({
    super.key,
    required this.tripId,
    this.kind = TripKind.intercity,
    this.cubit,
    this.onTripChanged,
  });

  final int tripId;

  /// Which entity the trip belongs to (ids can collide).
  final TripKind kind;

  /// Injectable for tests; defaults to the DI-registered cubit.
  final TripDetailsCubit? cubit;

  /// Called after a successful depart/arrive so the shell can
  /// refresh its trip lists.
  final VoidCallback? onTripChanged;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => cubit ?? sl<TripDetailsCubit>(param1: tripId, param2: kind)
        ..load(),
      child: _TripDetailsView(onTripChanged: onTripChanged),
    );
  }
}

class _TripDetailsView extends StatelessWidget {
  const _TripDetailsView({this.onTripChanged});

  final VoidCallback? onTripChanged;

  Future<void> _openShipmentCheck(BuildContext context, DriverTrip trip) async {
    final checked = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            ShipmentVerificationScreen(tripId: trip.id, kind: trip.kind),
      ),
    );
    if (checked == true && context.mounted) {
      onTripChanged?.call();
      context.read<TripDetailsCubit>().load();
    }
  }

  Future<void> _confirmHold(BuildContext context) async {
    final reason = await showHoldReasonDialog(context);
    if (reason != null && context.mounted) {
      context.read<TripDetailsCubit>().hold(reason: reason);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppScreenHeader(title: 'تفاصيل الرحلة'),
      body: BlocBuilder<TripDetailsCubit, TripDetailsState>(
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
          if (state.staleAt != null) ...[
            StaleNotice(fetchedAt: state.staleAt),
            const SizedBox(height: AppSpacing.md),
          ],
          HomeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // No second «تفاصيل الرحلة» title row under the
                // header — only the trip status chip remains.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusChip(label: trip.status.label),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(
                  label: 'فرع الإرسال',
                  value: state.branches.nameOf(
                    trip.sourceBranchId,
                    fallback: trip.sourceBranchName,
                  ),
                ),
                _DetailRow(
                  label: 'فرع التسليم',
                  value: state.branches.nameOf(
                    trip.destinationBranchId,
                    fallback: trip.destinationBranchName,
                  ),
                ),
                if (state.branches.sameCity(
                  trip.sourceBranchId,
                  trip.destinationBranchId,
                ))
                  const _DetailRow(
                    label: 'نوع النقل',
                    value: 'بين فرعين داخل نفس المدينة',
                  ),
                _DetailRow(label: 'عدد الشحنات', value: trip.shipmentsText),
                _DetailRow(label: 'إجمالي الوزن', value: trip.weightLabel),
                if (trip.vehicleModel != null ||
                    trip.vehiclePlate != null ||
                    trip.vehicleCapacityKg != null) ...[
                  _DetailRow(
                    label: 'المركبة',
                    value: trip.vehicleModel ?? 'مركبة مسجلة',
                  ),
                  // The number entered for the vehicle (its plate),
                  // never the database id (Ahmed, 2026-12-28).
                  _DetailRow(
                    label: 'رقم المركبة',
                    value: trip.vehiclePlate ?? 'غير مسجل',
                  ),
                  _DetailRow(
                    label: 'الحمولة القصوى',
                    value: trip.vehicleCapacityText,
                  ),
                ],
                // The trip identifier row: labelled «الرحلة» so it
                // never collides with the «رمز الرحلة» OTP banner
                // below (two different codes, one label each).
                _DetailRow(label: 'الرحلة', value: trip.displayCode),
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
                if (trip.isOnHold) ...[
                  if (trip.previousStatus != null)
                    _DetailRow(
                      label: 'الحالة قبل التعليق',
                      value: trip.previousStatus!.label,
                    ),
                  if (trip.heldAt != null)
                    _DetailRow(
                      label: 'وقت التعليق',
                      value: _formatDateTime(trip.heldAt!),
                    ),
                  if (trip.holdReason != null)
                    _DetailRow(label: 'سبب التعليق', value: trip.holdReason!),
                ],
              ],
            ),
          ),
          if (state.tripOtp != null && trip.checkStage != null) ...[
            const SizedBox(height: AppSpacing.xl),
            TripCodeBanner(code: state.tripOtp!),
            const SizedBox(height: AppSpacing.sm),
            Text(
              trip.driverCheckedAt(trip.checkStage!)
                  ? (trip.isScheduled
                        ? 'بانتظار أمين مخزن فرع الإرسال'
                        : 'بانتظار أمين مخزن فرع التسليم')
                  : (trip.isScheduled
                        ? 'اعرض هذا الرمز على أمين مخزن فرع الإرسال'
                        : 'اعرض نفس الرمز على أمين مخزن فرع التسليم'),
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (shipments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                const Expanded(child: SectionTitle('شحنات الرحلة')),
                if (trip.checkStage != null &&
                    trip.driverCheckedAt(trip.checkStage!))
                  const StatusChip(label: 'تم فحص الشحنات', icon: Icons.check),
              ],
            ),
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
          if (trip.checkStage != null &&
              !trip.driverCheckedAt(trip.checkStage!)) ...[
            AppButton(
              label: 'التحقق من الشحنات',
              height: 52,
              isLoading: state.submitting,
              showBusySpinner: false,
              onPressed: state.submitting
                  ? null
                  : () => _openShipmentCheck(context, trip),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (trip.checkStage != null) ...[
            AppButton.turquoise(
              label: 'تحديث الحالة',
              height: 48,
              isLoading: state.submitting,
              showBusySpinner: false,
              onPressed: state.submitting
                  ? null
                  : () {
                      onTripChanged?.call();
                      context.read<TripDetailsCubit>().load();
                    },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (trip.isOnHold) ...[
            AppButton.turquoise(
              label: 'استئناف',
              height: 48,
              isLoading: state.submitting,
              onPressed: state.submitting
                  ? null
                  : () => context.read<TripDetailsCubit>().resume(),
            ),
            const SizedBox(height: AppSpacing.md),
          ] else if (trip.canHold) ...[
            AppButton.secondary(
              label: 'تعليق',
              height: 48,
              isLoading: state.submitting,
              showBusySpinner: false,
              onPressed: state.submitting ? null : () => _confirmHold(context),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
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
          // One alignment for every row (Ahmed, 2026-12-31):
          // fixed label column, every value starts at the same
          // start edge (right in Arabic) — never some right,
          // some left.
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.start,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shipment.trackingNumber,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  shipment.parcelsText == null
                      ? shipment.weightText
                      : '${shipment.parcelsText} • ${shipment.weightText}',
                  style: theme.textTheme.bodyMedium,
                ),
                if (shipment.parcelWeightsText != null)
                  Text(
                    shipment.parcelWeightsText!,
                    style: theme.textTheme.bodyMedium,
                  ),
                if (shipment.status != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  StatusChip(label: shipment.status!.label),
                ],
                if (shipment.isOnHold && shipment.holdReason != null)
                  Text(
                    'سبب التعليق: ${shipment.holdReason}',
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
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
