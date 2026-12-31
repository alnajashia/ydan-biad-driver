import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The ONE header row every screen uses (Ahmed, 2026-12-29;
/// far-end icon removed on his order 2026-12-31): back button
/// at the start edge (right in Arabic RTL) and the title
/// geometrically centred on the screen — nothing at the far
/// (left) edge. There is never a back row sitting above a
/// title row, and no decorative icon anywhere.
///
/// Functional [actions] are the only exception and stay in the
/// same single row; no current screen passes any. Flat, no
/// shadow, no explanatory text.
class AppScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppScreenHeader({
    super.key,
    required this.title,
    this.showBack = true,
    this.onBack,
    this.actions = const [],
  });

  final String title;

  /// Pushed screens show the back button; shell tabs do not.
  final bool showBack;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;

  /// Functional end-edge actions, kept in the same single row.
  final List<Widget> actions;

  static const double height = 64;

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
              final startReserve = showBack ? 56.0 : AppSpacing.lg;
              final endReserve = actions.isNotEmpty
                  ? actions.length * 48.0 + AppSpacing.sm
                  : AppSpacing.lg;
              final titlePadding = math.max(startReserve, endReserve);
              return Stack(
                alignment: Alignment.center,
                children: [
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
