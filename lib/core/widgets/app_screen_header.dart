import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The ONE header row every screen uses (Ahmed, 2026-12-29):
/// back button at the start edge (right in Arabic RTL), the title
/// geometrically centred on the screen, and a small decorative
/// icon at the far end edge (left in RTL) — all in a single row.
/// There is never a back row sitting above a title row.
///
/// Functional [actions] replace the decorative icon at the end
/// edge (they are kept, never dropped); the decorative icon is
/// also dropped on narrow widths so the title never crowds.
/// Flat, no shadow, no explanatory text.
class AppScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppScreenHeader({
    super.key,
    required this.title,
    this.showBack = true,
    this.onBack,
    this.decorativeIcon,
    this.actions = const [],
  });

  final String title;

  /// Pushed screens show the back button; shell tabs do not.
  final bool showBack;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;

  /// Small decorative icon at the end edge, shown only when it
  /// fits: no [actions] competing for that edge and enough width.
  final IconData? decorativeIcon;

  /// Functional end-edge actions, kept in the same single row.
  final List<Widget> actions;

  static const double height = 64;

  /// Below this width the decorative icon is removed rather than
  /// crowding the centred title.
  static const double _decorativeMinWidth = 340;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor,
      elevation: 0,
      shadowColor: AppColors.transparent,
      surfaceTintColor: AppColors.transparent,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showDecorative =
                  decorativeIcon != null &&
                  actions.isEmpty &&
                  constraints.maxWidth >= _decorativeMinWidth;
              // Reserve only the space the two edges really take
              // (back button / actions / decorative icon), so a
              // long title ellipsizes only when it must.
              final startReserve = showBack ? 56.0 : AppSpacing.lg;
              final endReserve = actions.isNotEmpty
                  ? actions.length * 48.0 + AppSpacing.sm
                  : showDecorative
                  ? 52.0
                  : AppSpacing.lg;
              final titlePadding = math.max(startReserve, endReserve);
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Title first, centred on the full width so the
                  // back button / actions can never push it off
                  // centre; side padding keeps long titles clear
                  // of both edges and ellipsizes instead of
                  // overlapping them.
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: titlePadding),
                    child: Text(
                      title,
                      key: const ValueKey('app-screen-header-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style:
                          theme.appBarTheme.titleTextStyle ??
                          theme.textTheme.headlineSmall,
                    ),
                  ),
                  if (showBack)
                    PositionedDirectional(
                      start: AppSpacing.sm,
                      child: IconButton(
                        key: const ValueKey('app-screen-header-back'),
                        tooltip: 'رجوع',
                        // arrow_back is text-direction aware: it
                        // points right (toward the start edge) in
                        // Arabic RTL and left in LTR.
                        icon: const Icon(Icons.arrow_back),
                        onPressed:
                            onBack ?? () => Navigator.of(context).maybePop(),
                      ),
                    ),
                  if (actions.isNotEmpty)
                    PositionedDirectional(
                      end: AppSpacing.sm,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: actions,
                      ),
                    )
                  else if (showDecorative)
                    PositionedDirectional(
                      end: AppSpacing.lg,
                      child: Container(
                        key: const ValueKey('app-screen-header-icon'),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: AppRadius.borderMd,
                        ),
                        child: Icon(
                          decorativeIcon,
                          size: 19,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
