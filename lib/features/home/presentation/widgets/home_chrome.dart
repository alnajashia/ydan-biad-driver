import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The bordered white card used across all the driver designs.
class HomeCard extends StatelessWidget {
  const HomeCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.borderWidth = 1,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final double borderWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = Container(
      width: double.infinity,
      padding: padding ?? AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(
          color: borderColor ?? theme.colorScheme.outline,
          width: borderWidth,
        ),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return InkWell(onTap: onTap, borderRadius: AppRadius.borderLg, child: card);
  }
}

/// Bold section heading («ملخص الاسبوع», «الرحلة القادمة»…).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    );
  }
}

/// «صنعاء ← تعز» — origin, orange left-pointing arrow, destination.
/// The arrow is rendered inside an LTR scope so it always points
/// left, exactly as in the designs, regardless of the RTL layout.
class RouteRow extends StatelessWidget {
  const RouteRow({
    super.key,
    required this.fromCity,
    required this.toCity,
    this.fontSize = 16,
  });

  final String fromCity;
  final String toCity;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
    );
    return Row(
      children: [
        Text(fromCity, style: style),
        const Spacer(),
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Icon(Icons.arrow_back, color: AppColors.primary, size: 20),
        ),
        const Spacer(),
        Text(toCity, style: style),
      ],
    );
  }
}

/// Light inner box with a grey label over a value — used inside the
/// trip cards («عدد الشحنات: 30 شحنة», «الشحنات / السيارة / الوزن»).
class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.borderMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small pill chip («تبدأ قريباً», «حساب نشط», «✓ منجزة»…).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.icon,
    this.background = AppColors.secondaryLight,
    this.foreground = AppColors.secondaryDark,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.borderPill,
      ),
      // A long label («في الطريق إلى فرع التسليم») ellipsizes when
      // the parent bounds the chip, instead of overflowing the row.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final text = Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: foreground),
          );
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: foreground),
                const SizedBox(width: AppSpacing.xs),
              ],
              if (constraints.maxWidth.isFinite)
                Flexible(child: text)
              else
                text,
            ],
          );
        },
      ),
    );
  }
}

/// «01»-style index tab pinned to a shipment card's top corner.
class IndexTab extends StatelessWidget {
  const IndexTab({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppRadius.lg),
          bottomRight: Radius.circular(AppRadius.md),
        ),
      ),
      child: Text(
        index.toString().padLeft(2, '0'),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// App bar with a centred title and the RTL back arrow (pointing
/// right, toward the start edge) used by the pushed screens.
AppBar homeAppBar(BuildContext context, String title, {bool showBack = true}) {
  return AppBar(
    title: Text(title),
    leading: showBack
        ? IconButton(
            icon: const Directionality(
              textDirection: TextDirection.ltr,
              child: Icon(Icons.arrow_forward),
            ),
            onPressed: () => Navigator.of(context).maybePop(),
          )
        : null,
    automaticallyImplyLeading: false,
  );
}

/// «رمز الرحلة» — the ONE code the driver shows the source
/// warehouse keeper and then the destination keeper (Ahmed,
/// 2026-12-29), shown prominently wherever the trip appears:
/// notification, tasks, trip details, shipment check. No shadow;
/// the orange tint + big spaced digits carry it.
class TripCodeBanner extends StatelessWidget {
  const TripCodeBanner({super.key, required this.code, this.compact = false});

  final String code;

  /// Tasks-list size (one line) instead of the details size.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('trip-code-banner'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: compact ? AppSpacing.sm : AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: AppColors.primary),
      ),
      child: Row(
        children: [
          Icon(
            Icons.key_outlined,
            size: compact ? 18 : 22,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              'رمز الرحلة',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  code,
                  style:
                      (compact
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.headlineMedium)
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            letterSpacing: compact ? 4 : 6,
                          ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
