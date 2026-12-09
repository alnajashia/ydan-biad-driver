import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../domain/entities/vehicle.dart';
import '../cubit/vehicles_cubit.dart';
import '../widgets/home_chrome.dart';

/// «إدارة السيارات» — the driver's vehicles from GET /driver/vehicle.
///
/// Vehicles are registered to the driver by the administration;
/// the backend exposes no "choose current vehicle" endpoint, so
/// this screen is an honest read-only list (the design's
/// select-and-confirm step has no server counterpart).
class VehiclesScreen extends StatelessWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة السيارات'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: BlocBuilder<VehiclesCubit, VehiclesState>(
          builder: (context, state) {
            return switch (state) {
              VehiclesLoading() => const AppLoading(),
              VehiclesError(:final message) => AppErrorView(
                message: message,
                onRetry: () => context.read<VehiclesCubit>().load(),
              ),
              VehiclesLoaded(:final vehicles) => _buildList(
                context,
                vehicles,
              ),
            };
          },
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, List<Vehicle> vehicles) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () => context.read<VehiclesCubit>().refresh(),
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        children: [
          if (vehicles.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xxl),
              child: AppEmptyView(
                icon: Icons.directions_car_outlined,
                message:
                    'لا توجد مركبات مسجلة باسمك بعد.\n'
                    'تُسجَّل المركبات من قبل الإدارة.',
              ),
            )
          else ...[
            Text(
              'مركباتي المسجلة',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final vehicle in vehicles) ...[
              _VehicleCard(vehicle: vehicle),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ],
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = vehicle.status == VehicleStatus.active;
    return HomeCard(
      borderColor: isActive ? AppColors.secondary : null,
      borderWidth: isActive ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Icon(
                  Icons.local_shipping_outlined,
                  color: theme.colorScheme.onSurface,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      vehicle.detailsText,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (vehicle.status != null)
                StatusChip(label: vehicle.status!.label),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InfoBox(label: 'الحمولة القصوى', value: vehicle.capacityText),
        ],
      ),
    );
  }
}
