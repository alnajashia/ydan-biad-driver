import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The driver app's bottom navigation in the customer app's
/// design (Ahmed, 2026-12-31): a separate circular action
/// button at the far left and the five tabs in a pill bar at
/// the far right. The selected tab is a light-orange capsule
/// with a filled orange icon + its label; every unselected
/// tab is its icon only. Flat border, no shadow anywhere.
///
/// Icons are the customer app's downloaded SVGs: Phosphor for
/// every tab/action except Account, which is Tabler user
/// (licenses beside the assets). Vehicles/trips use Phosphor
/// car/path from the same set.
class DriverBottomNav extends StatelessWidget {
  const DriverBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.actionIcon,
    this.onAction,
    this.actionTooltip,
    this.badges = const {},
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Icon of the separate circular action button; null hides
  /// it (Account tab, like the customer app) and the pill bar
  /// stays at the far right.
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final String? actionTooltip;

  /// Brand badge counts by tab index (0 hides the badge).
  final Map<int, int> badges;

  static const List<String> labels = [
    'الرئيسية',
    'شحناتي',
    'سيارات',
    'رحلاتي',
    'حسابي',
  ];

  // (outline, filled) asset pairs.
  static const List<(String, String)> _icons = [
    ('assets/icons/nav/house.svg', 'assets/icons/nav/house-fill.svg'),
    ('assets/icons/nav/package.svg', 'assets/icons/nav/package-fill.svg'),
    ('assets/icons/nav/car.svg', 'assets/icons/nav/car-fill.svg'),
    ('assets/icons/nav/path.svg', 'assets/icons/nav/path-fill.svg'),
    (
      'assets/icons/nav/tabler-user.svg',
      'assets/icons/nav/tabler-user-filled.svg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final barColor = dark ? AppColors.surfaceDark : AppColors.surface;
    final selectedColor = AppColors.primaryTint(theme.brightness);
    final bar = Container(
      key: const ValueKey('bottom-nav-bar'),
      height: 64,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: barColor,
        borderRadius: AppRadius.borderPill,
        border: Border.all(
          color: dark ? AppColors.borderDark : AppColors.border,
        ),
      ),
      child: Directionality(
        textDirection: Directionality.of(context),
        child: Row(
          children: [
            for (var i = 0; i < _icons.length; i++)
              Expanded(
                flex: i == currentIndex ? 3 : 1,
                child: _tab(context, i, barColor, selectedColor),
              ),
          ],
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        // Positions are fixed by the customer reference:
        // action button far left, tabs far right.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              if (actionIcon != null) ...[
                _actionButton(context),
                const SizedBox(width: 10),
              ],
              Expanded(child: bar),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int i,
    Color barColor,
    Color selectedColor,
  ) {
    final selected = i == currentIndex;
    final label = labels[i];
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: () => onTap(i),
        borderRadius: AppRadius.borderPill,
        hoverColor: AppColors.primary.withValues(alpha: 0.08),
        splashColor: AppColors.primary.withValues(alpha: 0.14),
        highlightColor: AppColors.primary.withValues(alpha: 0.08),
        child: AnimatedContainer(
          duration: AppDurations.normal,
          curve: Curves.easeOut,
          height: 54,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: selected ? 8 : 4),
          decoration: BoxDecoration(
            color: selected ? selectedColor : AppColors.transparent,
            borderRadius: AppRadius.borderPill,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _badgedIcon(context, i, barColor),
                if (selected) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badgedIcon(BuildContext context, int i, Color barColor) {
    final selected = i == currentIndex;
    final icon = _NavSvgIcon(
      key: ValueKey('bottom-nav-icon-$i'),
      asset: selected ? _icons[i].$2 : _icons[i].$1,
      size: 27,
      color: selected
          ? AppColors.primary
          : (Theme.of(context).brightness == Brightness.dark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondary),
    );
    final count = badges[i] ?? 0;
    if (count <= 0) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        PositionedDirectional(
          top: -6,
          end: -8,
          child: Container(
            constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.borderPill,
              border: Border.all(color: barColor, width: 1.5),
            ),
            child: Text(
              count > 9 ? '9+' : '$count',
              style: const TextStyle(
                color: AppColors.onPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionButton(BuildContext context) {
    final enabled = onAction != null;
    final button = Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: enabled
            ? AppColors.primary
            : Theme.of(context).colorScheme.surface,
        // No stroke and no shadow ring around the action
        // button (Ahmed).
        shape: const CircleBorder(),
        elevation: 0,
        shadowColor: AppColors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          hoverColor: AppColors.white.withValues(alpha: 0.12),
          splashColor: AppColors.white.withValues(alpha: 0.18),
          highlightColor: AppColors.white.withValues(alpha: 0.10),
          onTap: enabled ? onAction : null,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(
              child: actionIcon == Icons.add_rounded
                  ? const _NavSvgIcon(
                      key: ValueKey('bottom-nav-action-add'),
                      asset: 'assets/icons/nav/plus.svg',
                      size: 32,
                      color: AppColors.onPrimary,
                    )
                  : actionIcon == Icons.search
                  ? const _NavSvgIcon(
                      key: ValueKey('bottom-nav-action-search'),
                      asset: 'assets/icons/nav/magnifying-glass.svg',
                      size: 29,
                      color: AppColors.onPrimary,
                    )
                  : Icon(actionIcon, size: 28, color: AppColors.onPrimary),
            ),
          ),
        ),
      ),
    );
    final tooltip = actionTooltip;
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// Downloaded SVG icon (Phosphor, Tabler for Account),
/// tinted to [color]; outline unselected, filled selected.
class _NavSvgIcon extends StatelessWidget {
  const _NavSvgIcon({
    super.key,
    required this.asset,
    required this.size,
    required this.color,
  });

  final String asset;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}
