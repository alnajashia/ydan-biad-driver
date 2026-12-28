import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/otp_code_field.dart';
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

  Future<void> _startVerification(BuildContext context, DriverTrip trip) async {
    // The verification flow pops with the trip OTP issued by depart
    // (or `null` when the driver backs out before departing).
    final otpCode = await Navigator.of(context).push<String?>(
      MaterialPageRoute<String?>(
        builder: (_) =>
            ShipmentVerificationScreen(tripId: trip.id, kind: trip.kind),
      ),
    );
    if (otpCode != null && context.mounted) {
      // The trip departed from the verification flow — show the
      // handover success (with the OTP) and refresh the shell's
      // trip lists.
      onTripChanged?.call();
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TripSuccessScreen(
            trip: trip,
            kind: TripSuccessKind.departed,
            otpCode: otpCode,
          ),
        ),
      );
    }
  }

  Future<void> _confirmArrive(
    BuildContext context,
    DriverTrip trip,
    String? storedOtp,
  ) async {
    // The arrive code is the SAME trip OTP the driver already
    // holds: prefill it from secure storage, let him correct it,
    // and send it with POST /trips/{id}/arrive {code}.
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          _ArriveCodeDialog(trip: trip, initialCode: storedOtp ?? ''),
    );
    if (code != null && context.mounted) {
      context.read<TripDetailsCubit>().arrive(code: code);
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
                  value: state.branches.nameOf(
                    trip.sourceBranchId,
                    fallback: trip.sourceBranchName,
                  ),
                ),
                _DetailRow(
                  label: 'الوجهة',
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
          if (trip.isScheduled && trip.isTransfer) ...[
            const SizedBox(height: AppSpacing.xl),
            HomeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_outlined,
                        size: 22,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'بانتظار تسليم الشحنات من أمين مخزن فرع المصدر',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'توجّه إلى أمين مخزن فرع المصدر لاستلام الشحنات. '
                    'بعد تسليمه ستظهر هنا حالة «قيد الإنجاز» ورمز '
                    'التسليم الذي تعطيه لأمين مخزن فرع الوجهة.',
                  ),
                ],
              ),
            ),
          ],
          if (trip.isInProgress && state.tripOtp != null) ...[
            const SizedBox(height: AppSpacing.xl),
            HomeCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_outlined,
                        size: 22,
                        color: theme.colorScheme.onSurface,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          trip.isTransfer
                              ? 'قيد الإنجاز — بانتظار تأكيد أمين مخزن فرع الوجهة'
                              : 'بانتظار تسليم الشحنات من أمين مخزن فرع المصدر',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    trip.isTransfer
                        ? 'سلّم الشحنات لأمين مخزن فرع الوجهة واعرض عليه '
                              'هذا الرمز ليؤكد الاستلام. تبقى الرحلة '
                              '«قيد الإنجاز» حتى يؤكد الاستلام.'
                        : 'اعرض هذا الرمز على أمين مخزن فرع المصدر '
                              'ليتحقق منه ويسلّمك الشحنات، وستعطي نفس '
                              'الرمز لأمين مخزن فرع الوجهة عند التسليم.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        state.tripOtp!,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                          letterSpacing: 6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: Text(trip.isTransfer ? 'رمز التسليم' : 'رمز الرحلة'),
                  ),
                ],
              ),
            ),
          ],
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
          if (trip.isScheduled && trip.isTransfer)
            Column(
              children: [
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
                AppButton.secondary(
                  label: 'رجوع',
                  height: 48,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            )
          else if (trip.isScheduled)
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'بدء',
                    height: 48,
                    isLoading: state.submitting,
                    showBusySpinner: false,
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
          else if (trip.isInProgress && trip.isTransfer)
            // No self-arrive: the destination warehouse keeper
            // confirms receipt with the code; the driver refreshes
            // to see the trip complete once he does.
            Column(
              children: [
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
                AppButton.secondary(
                  label: 'رجوع',
                  height: 48,
                  onPressed: () => Navigator.of(context).maybePop(),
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
                  showBusySpinner: false,
                  onPressed: state.submitting
                      ? null
                      : () => _confirmArrive(context, trip, state.tripOtp),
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

/// Arrive confirmation: the trip OTP, prefilled from the code the
/// driver already holds (secure storage), editable in case it was
/// re-read from the notifications list. Pops with the 6-digit code,
/// or `null` when the driver backs out.
class _ArriveCodeDialog extends StatefulWidget {
  const _ArriveCodeDialog({required this.trip, required this.initialCode});

  final DriverTrip trip;
  final String initialCode;

  @override
  State<_ArriveCodeDialog> createState() => _ArriveCodeDialogState();
}

class _ArriveCodeDialogState extends State<_ArriveCodeDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialCode,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final complete = _controller.text.trim().length == 6;
    // Explicit content width: AlertDialog sizes itself by intrinsic
    // width, which the boxes' LayoutBuilder cannot answer.
    final contentWidth = (MediaQuery.sizeOf(context).width - 80).clamp(
      240.0,
      360.0,
    );
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xxl,
      ),
      icon: const AppLottie(
        asset: AppLottieAssets.phoneVerification,
        size: 72,
        repeat: false,
      ),
      title: const Text('إنهاء الرحلة'),
      content: SizedBox(
        width: contentWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'وصلت إلى فرع الوجهة؟ أدخل رمز الرحلة الذي حصلت '
              'عليه عند بدء الرحلة ${widget.trip.tripNumber} — سيحوّل '
              'إنهاء الرحلة شحناتها إلى «في فرع الوجهة».',
            ),
            const SizedBox(height: AppSpacing.lg),
            OtpCodeField(
              label: 'رمز الرحلة',
              controller: _controller,
              autofocus: _controller.text.isEmpty,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Large single-press confirm: AppButton disables itself
            // from the first tap, so the arrive code can never be
            // submitted twice.
            AppButton(
              label: 'تأكيد الوصول',
              height: 56,
              onPressed: complete
                  ? () => Navigator.of(context).pop(_controller.text.trim())
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              label: 'رجوع',
              height: 52,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
