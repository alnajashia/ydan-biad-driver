import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trip_details_cubit.dart';
import '../widgets/home_chrome.dart';

/// «التحقق من الشحنات» as a pushed screen (from «بدء الرحلة» on
/// the trip details): back arrow + title, no bottom navigation.
/// Pops with the trip OTP issued by depart, or `null` when the
/// driver backs out before departing.
class ShipmentVerificationScreen extends StatelessWidget {
  const ShipmentVerificationScreen({
    super.key,
    required this.tripId,
    this.kind = TripKind.intercity,
  });

  final int tripId;
  final TripKind kind;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: homeAppBar(context, 'التحقق من الشحنات'),
      body: ShipmentVerificationBody(
        tripId: tripId,
        kind: kind,
        onDeparted: (otp) => Navigator.of(context).pop(otp),
      ),
    );
  }
}

/// The verification content itself, reused by
/// [ShipmentVerificationScreen] and by the «شحناتي» tab of the
/// home shell. It loads the trip's real shipments, lets the driver
/// tick each one off, and — once all are checked and confirmed —
/// departs the trip through POST /trips/{id}/depart.
class ShipmentVerificationBody extends StatelessWidget {
  const ShipmentVerificationBody({
    super.key,
    required this.tripId,
    this.kind = TripKind.intercity,
    this.tripNumber,
    this.onDeparted,
  });

  final int tripId;
  final TripKind kind;

  /// Shown in the header when known upfront (the shell tab);
  /// otherwise read from the loaded trip.
  final String? tripNumber;

  /// Called after the depart succeeds and the success dialog is
  /// dismissed, with the trip OTP issued by depart (or `null`
  /// when no code was returned).
  final ValueChanged<String?>? onDeparted;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TripDetailsCubit>(param1: tripId, param2: kind)..load(),
      child: _VerificationContent(
        fallbackTripNumber: tripNumber,
        onDeparted: onDeparted,
      ),
    );
  }
}

class _VerificationContent extends StatefulWidget {
  const _VerificationContent({this.fallbackTripNumber, this.onDeparted});

  final String? fallbackTripNumber;
  final ValueChanged<String?>? onDeparted;

  @override
  State<_VerificationContent> createState() => _VerificationContentState();
}

class _VerificationContentState extends State<_VerificationContent> {
  final Set<int> _checked = {};
  bool _successDialogShown = false;
  bool _confirming = false;

  void _toggle(int shipmentId) {
    setState(() {
      if (!_checked.add(shipmentId)) _checked.remove(shipmentId);
    });
  }

  Future<void> _confirmAndDepart(DriverTrip trip) async {
    if (_confirming) return;
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('بدء الرحلة'),
        content: Text(
          'تم التحقق من جميع الشحنات (${trip.shipmentsText}). '
          'بدء الرحلة الآن؟ ستستلم الشحنات من أمين مخزن فرع المصدر '
          'وتتحول إلى «في الطريق إلى فرع الوجهة».',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('بدء الرحلة'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (confirmed != true || !mounted) return;
    context.read<TripDetailsCubit>().depart();
  }

  Future<void> _onDeparted(TripDetailsLoaded state) async {
    if (_successDialogShown) return;
    _successDialogShown = true;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const AppLottie(
          asset: AppLottieAssets.successConfirmation,
          size: 96,
          repeat: false,
        ),
        title: const Text('تم التحقق من الشحنات وبدأت الرحلة'),
        content: const Text('تم استلام الشحنات من أمين مخزن فرع المصدر بنجاح.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    widget.onDeparted?.call(state.tripOtp);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripDetailsCubit, TripDetailsState>(
      listenWhen: (previous, current) =>
          current is TripDetailsLoaded &&
          current.completedAction == TripAction.depart,
      listener: (context, state) => _onDeparted(state as TripDetailsLoaded),
      builder: (context, state) {
        return switch (state) {
          TripDetailsLoading() => const AppLoading(),
          TripDetailsError(:final message) => AppErrorView(
            message: message,
            onRetry: () => context.read<TripDetailsCubit>().load(),
          ),
          TripDetailsLoaded() => _buildContent(context, state),
        };
      },
    );
  }

  Widget _buildContent(BuildContext context, TripDetailsLoaded state) {
    final theme = Theme.of(context);
    final trip = state.trip;
    final shipments = trip.shipments ?? const <TripShipment>[];
    final total = shipments.length;
    final allChecked = total > 0 && _checked.length >= total;

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              children: [
                Center(
                  child: Text(
                    '#${widget.fallbackTripNumber ?? trip.tripNumber}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Text(
                    'تم التحقق من ${_checked.length} من $total',
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: ClipRRect(
                    borderRadius: AppRadius.borderPill,
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : _checked.length / total,
                      minHeight: 9,
                      backgroundColor: theme.colorScheme.surfaceContainerLow,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Text(
                    'يرجى التحقق من جميع الشحنات المعلنة',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (total == 0)
                  const AppEmptyView(
                    icon: Icons.inventory_2_outlined,
                    message: 'لا توجد شحنات مسندة إلى هذه الرحلة بعد',
                  )
                else
                  for (var i = 0; i < shipments.length; i++) ...[
                    _ShipmentCard(
                      index: i,
                      shipment: shipments[i],
                      checked: _checked.contains(shipments[i].id),
                      onTap: () => _toggle(shipments[i].id),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                if (state.actionError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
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
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: ElevatedButton(
              onPressed: (allChecked && !state.submitting && !_confirming)
                  ? () => _confirmAndDepart(trip)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor: theme.colorScheme.surfaceContainerLow,
                disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(48),
              ),
              child: state.submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('تم التحقق'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({
    required this.index,
    required this.shipment,
    required this.checked,
    required this.onTap,
  });

  final int index;
  final TripShipment shipment;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        HomeCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: checked
                      ? AppColors.secondary
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 30,
                  color: checked
                      ? AppColors.white
                      : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shipment.trackingNumber,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'الوزن: ${shipment.weightText}'
                      '${shipment.parcelsText != null ? ' • ${shipment.parcelsText}' : ''}'
                      '${shipment.status != null ? ' • ${shipment.status!.label}' : ''}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (shipment.parcelWeightsText != null)
                      Text(
                        shipment.parcelWeightsText!,
                        style: theme.textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: checked ? AppColors.secondary : null,
                  border: checked
                      ? null
                      : Border.all(
                          color: theme.colorScheme.onSurfaceVariant,
                          width: 1.5,
                        ),
                ),
                child: checked
                    ? const Icon(Icons.check, size: 18, color: AppColors.white)
                    : null,
              ),
            ],
          ),
        ),
        Positioned(top: 0, left: 0, child: IndexTab(index: index + 1)),
      ],
    );
  }
}
