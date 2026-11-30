import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/vehicle.dart';
import '../widgets/home_chrome.dart';

/// «إدارة السيارات» — the current vehicle card plus the selectable
/// vehicle list; confirming applies the selection.
class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  int _currentIndex = 0;
  int _selectedIndex = 0;

  Vehicle get _current => Vehicle.sample[_currentIndex];

  void _confirm() {
    setState(() => _currentIndex = _selectedIndex);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم تغيير السيارة إلى ${_current.name}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة السيارات'),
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
              'السيارة المستخدمة حالياً',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeCard(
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
                              _current.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              _current.currentDetails,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const StatusChip(label: 'السيارة المستخدمة الآن'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'اختر سيارة أخرى للعمل',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < Vehicle.sample.length; i++) ...[
              _VehicleOptionCard(
                vehicle: Vehicle.sample[i],
                selected: i == _selectedIndex,
                onSelect: () => setState(() => _selectedIndex = i),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'تأكيد تغيير السيارة',
              height: 48,
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleOptionCard extends StatelessWidget {
  const _VehicleOptionCard({
    required this.vehicle,
    required this.selected,
    required this.onSelect,
  });

  final Vehicle vehicle;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      onTap: onSelect,
      borderColor: selected ? AppColors.secondary : null,
      borderWidth: selected ? 1.5 : 1,
      child: Row(
        children: [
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
                Text(vehicle.capacityText, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          Switch(
            value: selected,
            onChanged: (_) => onSelect(),
          ),
        ],
      ),
    );
  }
}
