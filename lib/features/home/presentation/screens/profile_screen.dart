import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/screens/change_password_screen.dart';
import '../../../theme/presentation/cubit/theme_cubit.dart';
import '../cubit/trips_cubit.dart';
import '../cubit/vehicles_cubit.dart';
import '../widgets/home_chrome.dart';

/// «حسابي» — driver identity from the auth session (GET /user),
/// «الموقع الحالي» (city - district, branch, متاح/في رحلة) as the
/// server last recorded it, real stats (trips + vehicles), app
/// settings and logout. Opening the tab and pull-to-refresh both
/// re-read the user from the server, so the location follows the
/// latest warehouse-keeper OTP handover.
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
  void initState() {
    super.initState();
    // Fresh location/availability from the server on open; the
    // shell also refreshes when the tab is re-selected.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().refreshCurrentUser();
    });
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<AuthCubit>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthCubit>().currentUser;
    final tripsState = context.watch<TripsCubit>().state;
    final vehiclesState = context.watch<VehiclesCubit>().state;
    final totalTrips = tripsState is TripsLoaded ? tripsState.totalTrips : null;
    final vehiclesCount = vehiclesState is VehiclesLoaded
        ? vehiclesState.vehicles.length
        : null;
    final location = user?.currentLocation;
    // Server availability wins; until the server sends it, an
    // in-progress trip is the truth on the ground.
    final availability =
        user?.availability ??
        (tripsState is TripsLoaded
            ? (tripsState.trips.any((trip) => trip.isInProgress)
                  ? DriverAvailability.onTrip
                  : DriverAvailability.available)
            : null);

    return Scaffold(
      appBar: const AppScreenHeader(
        title: 'حسابي',
        showBack: false,
        decorativeIcon: Icons.person_outline,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              context.read<AuthCubit>().refreshCurrentUser(),
              context.read<TripsCubit>().refresh(),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            children: [
              if (context.watch<AuthCubit>().userStaleAt != null) ...[
                StaleNotice(fetchedAt: context.watch<AuthCubit>().userStaleAt),
                const SizedBox(height: AppSpacing.md),
              ],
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
                      child: Center(
                        child: Text(
                          user?.initial ?? '؟',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      user?.fullName ?? '',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text('سائق وناقل معتمد', style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                    StatusChip(
                      label: user?.isActive == true
                          ? 'حساب نشط'
                          : 'حساب غير مفعّل',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              Text(
                'الموقع الحالي',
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
                      label: 'الموقع الحالي',
                      value: location?.cityDistrictLabel ?? 'لم يحدد بعد',
                    ),
                    const Divider(height: 1),
                    _ProfileRow(
                      label: 'الفرع الحالي',
                      value: location?.branchName ?? 'لم يحدد بعد',
                    ),
                    const Divider(height: 1),
                    _ProfileRow(
                      label: 'الحالة',
                      trailing: availability == null
                          ? Text(
                              'لم يحدد بعد',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            )
                          : StatusChip(label: availability.label),
                    ),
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
                    _ProfileRow(
                      label: 'رقم الهاتف',
                      value: user == null
                          ? null
                          : Formatters.yemeniPhone(user.phone),
                    ),
                    const Divider(height: 1),
                    _ProfileRow(
                      label: 'المركبات المسجلة',
                      value: vehiclesCount == null
                          ? null
                          : Formatters.vehicles(vehiclesCount),
                      onTap: widget.onOpenVehicles,
                    ),
                    const Divider(height: 1),
                    _ProfileRow(
                      label: 'إجمالي الرحلات',
                      value: totalTrips == null
                          ? null
                          : Formatters.trips(totalTrips),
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
                            onChanged: (value) =>
                                context.read<ThemeCubit>().setMode(
                                  value ? ThemeMode.dark : ThemeMode.light,
                                ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Personal data above is read-only (the administration
              // manages it); the password is the one thing the driver
              // may change himself.
              Text(
                'الأمان',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              HomeCard(
                padding: EdgeInsets.zero,
                child: _ProfileRow(
                  label: 'تغيير كلمة المرور',
                  showChevron: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ChangePasswordScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: 'تسجيل الخروج',
                variant: AppButtonVariant.secondary,
                icon: Icons.logout,
                height: 48,
                showBusySpinner: false,
                onPressed: _confirmLogout,
              ),
            ],
          ),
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
          else if (value != null || showChevron)
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value != null)
                    Flexible(
                      child: Text(
                        value!,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (showChevron) ...[
                    if (value != null) const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.chevron_left,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
