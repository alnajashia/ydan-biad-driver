import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/stale_notice.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/screens/change_password_screen.dart';
import '../../../theme/presentation/cubit/theme_cubit.dart';
import '../cubit/trips_cubit.dart';
import '../cubit/vehicles_cubit.dart';
import '../widgets/home_chrome.dart';

/// «حسابي» in the customer app's design (Ahmed, 2026-12-31):
/// plain background, the original rounded cards — identity
/// card with the gender avatar in a brand ring, name, phone
/// and account status, then grouped expandable sections with
/// icon-tile rows. Driver data is unchanged: «الموقع الحالي»
/// (city - district, branch, متاح/في رحلة) as the server last
/// recorded it, real stats (trips + vehicles), app settings
/// and logout. Opening the tab and pull-to-refresh both
/// re-read the user from the server, so the location follows
/// the latest warehouse-keeper OTP handover.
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
      appBar: const AppScreenHeader(title: 'حسابي', showBack: false),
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
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              if (context.watch<AuthCubit>().userStaleAt != null) ...[
                StaleNotice(fetchedAt: context.watch<AuthCubit>().userStaleAt),
                const SizedBox(height: AppSpacing.md),
              ],
              _identityCard(context, user),
              const SizedBox(height: AppSpacing.lg),
              _section(
                context,
                icon: Icons.place_outlined,
                title: 'الموقع الحالي',
                rows: [
                  _ProfileRow(
                    icon: Icons.location_city_outlined,
                    label: 'الموقع الحالي',
                    value: location?.cityDistrictLabel ?? 'لم يحدد بعد',
                  ),
                  const Divider(height: 1, indent: 68),
                  _ProfileRow(
                    icon: Icons.storefront_outlined,
                    label: 'الفرع الحالي',
                    value: location?.branchName ?? 'لم يحدد بعد',
                  ),
                  const Divider(height: 1, indent: 68),
                  _ProfileRow(
                    icon: Icons.work_outline,
                    label: 'الحالة',
                    trailing: availability == null
                        ? Text(
                            'لم يحدد بعد',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : StatusChip(label: availability.label),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                context,
                icon: Icons.bar_chart_outlined,
                title: 'البيانات والإحصائيات',
                rows: [
                  _ProfileRow(
                    icon: Icons.phone_outlined,
                    label: 'رقم الهاتف',
                    value: user == null
                        ? null
                        : Formatters.yemeniPhone(user.phone),
                    valueLtr: true,
                  ),
                  const Divider(height: 1, indent: 68),
                  _ProfileRow(
                    icon: Icons.directions_car_outlined,
                    label: 'المركبات المسجلة',
                    value: vehiclesCount == null
                        ? null
                        : Formatters.vehicles(vehiclesCount),
                    onTap: widget.onOpenVehicles,
                  ),
                  const Divider(height: 1, indent: 68),
                  _ProfileRow(
                    icon: Icons.route_outlined,
                    label: 'إجمالي الرحلات',
                    value: totalTrips == null
                        ? null
                        : Formatters.trips(totalTrips),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                context,
                icon: Icons.tune_outlined,
                title: 'إعدادات التطبيق',
                rows: [
                  _ProfileRow(
                    icon: Icons.notifications_outlined,
                    label: 'إشعارات الرحلات الجديدة',
                    trailing: Switch(
                      value: _notifications,
                      activeTrackColor: AppColors.primary,
                      activeThumbColor: AppColors.white,
                      onChanged: (value) =>
                          setState(() => _notifications = value),
                    ),
                  ),
                  const Divider(height: 1, indent: 68),
                  const _ProfileRow(
                    icon: Icons.language_outlined,
                    label: 'اللغة',
                    value: 'العربية',
                    showChevron: true,
                  ),
                  const Divider(height: 1, indent: 68),
                  BlocBuilder<ThemeCubit, ThemeMode>(
                    builder: (context, mode) {
                      return _ProfileRow(
                        icon: Icons.brightness_6_outlined,
                        label: 'الوضع الليلي (Dark Mode)',
                        trailing: Switch(
                          value: mode == ThemeMode.dark,
                          activeTrackColor: AppColors.primary,
                          activeThumbColor: AppColors.white,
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
              const SizedBox(height: AppSpacing.md),
              // Personal data above is read-only (the administration
              // manages it); the password is the one thing the driver
              // may change himself.
              _section(
                context,
                icon: Icons.shield_outlined,
                title: 'الأمان',
                rows: [
                  _ProfileRow(
                    icon: Icons.lock_outline,
                    label: 'تغيير كلمة المرور',
                    showChevron: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              OutlinedButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_outlined),
                label: const Text('تسجيل الخروج'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.borderPill,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }

  /// Expandable settings section (customer design): header
  /// row with icon tile + title + chevron, rows inside.
  Widget _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> rows,
  }) {
    return _card(
      context,
      Theme(
        data: Theme.of(context).copyWith(dividerColor: AppColors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryTint(Theme.of(context).brightness),
              borderRadius: AppRadius.borderMd,
            ),
            child: Icon(icon, size: 21, color: AppColors.primary),
          ),
          title: Text(title, style: Theme.of(context).textTheme.titleMedium),
          children: rows,
        ),
      ),
    );
  }

  Widget _identityCard(BuildContext context, AppUser? user) {
    final theme = Theme.of(context);
    final active = user?.isActive == true;
    return _card(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xxl,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          children: [
            _ProfileAvatar(user: user, radius: 52),
            const SizedBox(height: AppSpacing.md),
            Text(
              user?.fullName ?? '',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                user == null ? '' : Formatters.yemeniPhone(user.phone),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'سائق وناقل معتمد',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.secondaryTint(theme.brightness)
                    : AppColors.warningTint(theme.brightness),
                borderRadius: AppRadius.borderPill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    active
                        ? Icons.verified_outlined
                        : Icons.hourglass_top_outlined,
                    size: 16,
                    color: active ? AppColors.secondary : AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    active ? 'حساب نشط' : 'حساب غير مفعّل',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: active ? AppColors.secondary : AppColors.warning,
                    ),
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

/// Gender avatar (the customer app's artwork, circular) inside
/// a brand ring: orange ring, turquoise accent dot. Unknown
/// gender falls back to the name initial — never a guessed
/// avatar.
class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.user, this.radius = 52});

  final AppUser? user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final asset = switch (user?.gender) {
      Gender.male => 'assets/images/avatar_male.png',
      Gender.female => 'assets/images/avatar_female.png',
      null => null,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2.5),
          ),
          child: CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.primaryTint(
              Theme.of(context).brightness,
            ),
            backgroundImage: asset == null ? null : AssetImage(asset),
            child: asset == null
                ? Text(
                    user?.initial ?? '؟',
                    style: TextStyle(
                      fontSize: radius * 0.8,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  )
                : null,
          ),
        ),
        PositionedDirectional(
          end: 2,
          bottom: 2,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: 2.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One settings row (customer design): leading icon in a soft
/// brand tile, title, value/trailing, chevron when tappable.
class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    this.value,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.valueLtr = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;

  /// Phone numbers read left-to-right even in Arabic.
  final bool valueLtr;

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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryTint(theme.brightness),
              borderRadius: AppRadius.borderMd,
            ),
            child: Icon(icon, size: 21, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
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
                        textDirection: valueLtr ? TextDirection.ltr : null,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (showChevron || onTap != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.chevron_right,
                      size: 22,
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
