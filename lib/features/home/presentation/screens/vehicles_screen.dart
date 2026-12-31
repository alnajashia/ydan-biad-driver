import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../domain/entities/vehicle.dart';
import '../cubit/vehicles_cubit.dart';
import '../widgets/home_chrome.dart';
import 'vehicle_form_screen.dart';

/// «إدارة السيارات» — the driver's own vehicles
/// (GET /driver/vehicles). He adds vehicles himself; any number
/// may be تعمل at once (لا تعمل = faulty). After adding, only
/// الحمولة القصوى and تعمل/لا تعمل may change — plate, type,
/// model and year are read-only.
class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key, this.addSignal});

  /// Bumped by the bottom nav's circular «+» button to open
  /// the add-vehicle form.
  final ValueNotifier<int>? addSignal;

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  /// Null = الكل; otherwise تعمل / لا تعمل only.
  VehicleStatus? _filter;

  @override
  void initState() {
    super.initState();
    widget.addSignal?.addListener(_onAddSignal);
  }

  void _onAddSignal() {
    if (mounted) _openAdd();
  }

  @override
  void dispose() {
    widget.addSignal?.removeListener(_onAddSignal);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openAdd() async {
    final cubit = context.read<VehiclesCubit>();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => VehicleFormScreen.add(cubit: cubit),
      ),
    );
  }

  Future<void> _openEdit(Vehicle vehicle) async {
    final cubit = context.read<VehiclesCubit>();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => VehicleFormScreen.edit(cubit: cubit, vehicle: vehicle),
      ),
    );
  }

  Future<void> _toggle(Vehicle vehicle) async {
    final failure = await context.read<VehiclesCubit>().toggleStatus(vehicle);
    if (failure != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  List<Vehicle> _visible(List<Vehicle> vehicles) {
    final query = _query.trim().toLowerCase();
    return vehicles.where((vehicle) {
      if (_filter != null && vehicle.status != _filter) return false;
      if (query.isEmpty) return true;
      final haystack = [
        vehicle.name,
        vehicle.plateNumber,
        vehicle.displayTypeLabel ?? '',
        vehicle.year?.toString() ?? '',
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppScreenHeader(title: 'إدارة السيارات', showBack: false),
      body: SafeArea(
        child: BlocBuilder<VehiclesCubit, VehiclesState>(
          builder: (context, state) {
            return switch (state) {
              VehiclesLoading() => const AppLoading(),
              VehiclesError(:final message) => AppErrorView(
                message: message,
                onRetry: () => context.read<VehiclesCubit>().load(),
              ),
              VehiclesLoaded() => _buildList(context, state),
            };
          },
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, VehiclesLoaded state) {
    final theme = Theme.of(context);
    final vehicles = state.vehicles;
    final visible = _visible(vehicles);
    final working = vehicles.where((v) => v.isWorking).length;
    return RefreshIndicator(
      onRefresh: () => context.read<VehiclesCubit>().refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        children: [
          if (state.staleAt != null) ...[
            StaleNotice(fetchedAt: state.staleAt),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: 'إضافة مركبة',
            icon: Icons.add,
            showBusySpinner: false,
            onPressed: _openAdd,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSearchField(
            controller: _searchCtrl,
            hintText: 'ابحث برقم المركبة أو الموديل أو النوع',
            showClear: _query.isNotEmpty,
            onClear: () => setState(() => _query = ''),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(null, 'الكل (${vehicles.length})'),
                _filterChip(VehicleStatus.active, 'تعمل ($working)'),
                _filterChip(
                  VehicleStatus.inactive,
                  'لا تعمل (${vehicles.length - working})',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'مركباتي المسجلة • ${Formatters.vehicles(visible.length)}',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: AppEmptyView(
                icon: Icons.directions_car_outlined,
                message: vehicles.isEmpty
                    ? 'لا توجد مركبات مسجلة باسمك بعد'
                    : 'لا توجد نتائج مطابقة لبحثك',
                actionLabel: vehicles.isEmpty ? 'إضافة مركبة' : null,
                onAction: vehicles.isEmpty ? _openAdd : null,
              ),
            )
          else
            for (final vehicle in visible) ...[
              _VehicleCard(
                vehicle: vehicle,
                busy: state.busyIds.contains(vehicle.id),
                onToggle: () => _toggle(vehicle),
                onEdit: () => _openEdit(vehicle),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
        ],
      ),
    );
  }

  Widget _filterChip(VehicleStatus? status, String label) {
    final isSelected = _filter == status;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => setState(() => _filter = status),
        selectedColor: AppColors.primaryTint(Theme.of(context).brightness),
        labelStyle: TextStyle(
          color: isSelected ? AppColors.primary : null,
          fontWeight: isSelected ? FontWeight.w700 : null,
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.busy,
    required this.onToggle,
    required this.onEdit,
  });

  final Vehicle vehicle;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWorking = vehicle.isWorking;
    return HomeCard(
      borderColor: isWorking ? AppColors.secondary : null,
      borderWidth: isWorking ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint(theme.brightness),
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
              StatusChip(
                label: isWorking ? 'تعمل' : 'لا تعمل',
                background: isWorking
                    ? AppColors.successTint(theme.brightness)
                    : AppColors.errorTint(theme.brightness),
                foreground: isWorking ? AppColors.success : AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InfoBox(label: 'الحمولة القصوى', value: vehicle.capacityText),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  isWorking ? 'تعمل' : 'لا تعمل',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (busy)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              else
                Switch(value: isWorking, onChanged: (_) => onToggle()),
              const SizedBox(width: AppSpacing.sm),
              AppButton.secondary(
                label: 'تعديل',
                icon: Icons.edit_outlined,
                expanded: false,
                showBusySpinner: false,
                onPressed: busy ? null : onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
