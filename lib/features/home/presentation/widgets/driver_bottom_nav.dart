import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The driver app's bottom navigation — five tabs.
///
/// The designs are inconsistent (Home/Trips/Profile show
/// الرئيسية/شحناتي/رحلاتي/حسابي while Vehicles shows
/// الرئيسية/سيارات/رحلاتي/حسابي), so the nav unifies all five
/// destinations: الرئيسية، شحناتي، سيارات، رحلاتي، حسابي.
/// The active tab is brand orange; the rest are grey.
class DriverBottomNav extends StatelessWidget {
  const DriverBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const List<(IconData, IconData, String)> items = [
    (Icons.home, Icons.home_outlined, 'الرئيسية'),
    (Icons.inventory_2, Icons.inventory_2_outlined, 'شحناتي'),
    (Icons.directions_car, Icons.directions_car_outlined, 'سيارات'),
    (Icons.route, Icons.route_outlined, 'رحلاتي'),
    (Icons.person, Icons.person_outline, 'حسابي'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          i == currentIndex ? items[i].$1 : items[i].$2,
                          size: 24,
                          color: i == currentIndex
                              ? AppColors.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          items[i].$3,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: i == currentIndex
                                ? AppColors.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
