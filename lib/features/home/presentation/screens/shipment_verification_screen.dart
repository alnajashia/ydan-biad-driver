import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/info_icon_button.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trip_details_cubit.dart';
import '../widgets/home_chrome.dart';

/// «التحقق من الشحنات» as a pushed screen (from the trip
/// details): back arrow + title, no bottom navigation.
/// Pops `true` once the «تم» check reached the server.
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
      appBar: const AppScreenHeader(
        title: 'التحقق من الشحنات',
        decorativeIcon: Icons.fact_check_outlined,
      ),
      body: ShipmentVerificationBody(
        tripId: tripId,
        kind: kind,
        onChecked: () => Navigator.of(context).pop(true),
      ),
    );
  }
}

/// The shipment check itself, reused by
/// [ShipmentVerificationScreen] and by the «شحناتي» tab.
///
/// Ahmed (2026-12-29): the driver ticks every shipment (or
/// «تحديد الكل»), then presses «تم» — that sends the check to the
/// server (`driver_checked`). At the source the keeper cannot
/// depart the trip until it lands; at the destination the keeper
/// cannot receive it until the same check lands there. The ONE
/// trip code sits prominent at the top for both keepers.
class ShipmentVerificationBody extends StatelessWidget {
  const ShipmentVerificationBody({
    super.key,
    required this.tripId,
    this.kind = TripKind.intercity,
    this.tripNumber,
    this.onChecked,
  });

  final int tripId;
  final TripKind kind;

  /// Shown in the header when known upfront (the shell tab);
  /// otherwise read from the loaded trip.
  final String? tripNumber;

  /// Called once the server accepts the «تم» check.
  final VoidCallback? onChecked;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TripDetailsCubit>(param1: tripId, param2: kind)..load(),
      child: _VerificationContent(
        fallbackTripNumber: tripNumber,
        onChecked: onChecked,
      ),
    );
  }
}

class _VerificationContent extends StatefulWidget {
  const _VerificationContent({this.fallbackTripNumber, this.onChecked});

  final String? fallbackTripNumber;
  final VoidCallback? onChecked;

  @override
  State<_VerificationContent> createState() => _VerificationContentState();
}

class _VerificationContentState extends State<_VerificationContent> {
  final Set<int> _checked = {};
  String? _syncedKey;
  bool _notifiedChecked = false;

  void _syncFromTrip(DriverTrip trip) {
    final stage = trip.checkStage;
    final key = '${trip.kind.name}-${trip.id}-${stage?.value}';
    if (_syncedKey == key) return;
    _syncedKey = key;
    final shipments = trip.shipments ?? const <TripShipment>[];
    final alreadyChecked = stage != null && trip.driverCheckedAt(stage);
    setState(() {
      _checked
        ..clear()
        ..addAll(
          alreadyChecked
              ? shipments.map((s) => s.id)
              : shipments.where((s) => s.driverChecked).map((s) => s.id),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripDetailsCubit, TripDetailsState>(
      listenWhen: (previous, current) => current is TripDetailsLoaded,
      listener: (context, state) {
        if (state is! TripDetailsLoaded) return;
        _syncFromTrip(state.trip);
        if (state.completedAction == TripAction.driverCheck &&
            !_notifiedChecked) {
          _notifiedChecked = true;
          widget.onChecked?.call();
        }
      },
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
    final stage = trip.checkStage;
    final alreadyChecked = stage != null && trip.driverCheckedAt(stage);
    final checkedCount = alreadyChecked
        ? total
        : shipments.where((s) => _checked.contains(s.id)).length;
    final allChecked = total > 0 && checkedCount >= total;
    final locked = alreadyChecked || state.submitting || stage == null;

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
                if (state.staleAt != null) ...[
                  StaleNotice(fetchedAt: state.staleAt),
                  const SizedBox(height: AppSpacing.md),
                ],
                Center(
                  child: Text(
                    '#${widget.fallbackTripNumber ?? trip.displayCode}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (state.tripOtp != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  TripCodeBanner(code: state.tripOtp!),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (stage != null)
                      Flexible(child: StatusChip(label: 'فحص ${stage.label}')),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'تم التحقق من $checkedCount من $total',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: ClipRRect(
                    borderRadius: AppRadius.borderPill,
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : checkedCount / total,
                      minHeight: 9,
                      backgroundColor: theme.colorScheme.surfaceContainerLow,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (alreadyChecked) ...[
                  HomeCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'تم فحص الشحنات',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        InfoIconButton(
                          title: 'تم فحص الشحنات',
                          body: stage == DriverCheckStage.source
                              ? 'بانتظار أمين مخزن فرع الإرسال لتأكيد '
                                    'تسليم الشحنات إليك.'
                              : 'بانتظار أمين مخزن فرع التسليم لتأكيد '
                                    'استلام الشحنات منك.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (total == 0)
                  const AppEmptyView(
                    icon: Icons.inventory_2_outlined,
                    message: 'لا توجد شحنات مسندة إلى هذه الرحلة بعد',
                  )
                else ...[
                  HomeCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    onTap: locked
                        ? null
                        : () => setState(() {
                            if (allChecked) {
                              _checked.clear();
                            } else {
                              _checked.addAll(shipments.map((s) => s.id));
                            }
                          }),
                    child: Row(
                      children: [
                        Checkbox(
                          value: allChecked,
                          onChanged: locked
                              ? null
                              : (_) => setState(() {
                                  if (allChecked) {
                                    _checked.clear();
                                  } else {
                                    _checked.addAll(shipments.map((s) => s.id));
                                  }
                                }),
                        ),
                        Text(
                          'تحديد الكل',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$checkedCount / $total',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (var i = 0; i < shipments.length; i++) ...[
                    _ShipmentCard(
                      index: i,
                      shipment: shipments[i],
                      checked:
                          alreadyChecked || _checked.contains(shipments[i].id),
                      onTap: locked
                          ? null
                          : () => setState(() {
                              if (!_checked.add(shipments[i].id)) {
                                _checked.remove(shipments[i].id);
                              }
                            }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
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
              onPressed: (allChecked && !locked)
                  ? () => context.read<TripDetailsCubit>().confirmDriverCheck(
                      stage: stage,
                      shipmentIds: shipments.map((s) => s.id).toList(),
                    )
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor: theme.colorScheme.surfaceContainerLow,
                disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(52),
              ),
              child: state.submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text(
                      'تم',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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
  final VoidCallback? onTap;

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
