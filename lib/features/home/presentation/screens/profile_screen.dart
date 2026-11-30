import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../theme/presentation/cubit/theme_cubit.dart';
import '../../domain/entities/driver_profile.dart';
import '../widgets/home_chrome.dart';

/// «حسابي» — driver identity card, stats and app settings.
/// The dark-mode switch is wired to the theme feature's
/// [ThemeCubit], so it really switches the app theme.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onOpenVehicles});

  final VoidCallback onOpenVehicles;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = DriverProfile.sample;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          children: [
            // Identity card.
            HomeCard(
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: AppColors.secondary,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    profile.fullName,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    profile.verifiedRoleLabel,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const StatusChip(label: 'حساب نشط'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            Text(
              'البيانات والإحصائيات',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileRow(label: 'رقم الهاتف', value: profile.phone),
                  const Divider(height: 1),
                  _ProfileRow(
                    label: 'المركبات المسجلة',
                    value: '${profile.registeredVehicles} مركبات',
                    onTap: widget.onOpenVehicles,
                  ),
                  const Divider(height: 1),
                  _ProfileRow(
                    label: 'إجمالي الرحلات',
                    value: '${profile.totalTrips} رحلة',
                  ),
                  const Divider(height: 1),
                  _ProfileRow(
                    label: 'التقييم العام',
                    value: '⭐ ${profile.rating}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),

            Text(
              'إعدادات التطبيق',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileRow(
                    label: 'إشعارات الرحلات الجديدة',
                    trailing: Switch(
                      value: _notifications,
                      onChanged: (value) =>
                          setState(() => _notifications = value),
                    ),
                  ),
                  const Divider(height: 1),
                  const _ProfileRow(
                    label: 'اللغة',
                    value: 'العربية',
                    showChevron: true,
                  ),
                  const Divider(height: 1),
                  BlocBuilder<ThemeCubit, ThemeMode>(
                    builder: (context, mode) {
                      return _ProfileRow(
                        label: 'الوضع الليلي (Dark Mode)',
                        trailing: Switch(
                          value: mode == ThemeMode.dark,
                          onChanged: (value) => context
                              .read<ThemeCubit>()
                              .setMode(
                                value ? ThemeMode.dark : ThemeMode.light,
                              ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.label,
    this.value,
    this.trailing,
    this.showChevron = false,
    this.onTap,
  });

  final String label;
  final String? value;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (trailing != null)
            trailing!
          else if (value != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value!,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (showChevron) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_left,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
