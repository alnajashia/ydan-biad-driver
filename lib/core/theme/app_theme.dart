import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// The single source of truth for the app's look — light and dark.
/// Brand: vibrant orange primary, refined teal secondary, crisp Almarai
/// typography, and flat bordered surfaces — no box
/// shadows or elevation anywhere (Ahmed).
abstract final class AppTheme {
  static ThemeData get light => _build(_Palette.light);
  static ThemeData get dark => _build(_Palette.dark);

  static ThemeData _build(_Palette p) {
    final isDark = p.brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: p.brightness,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryTint(p.brightness),
      onPrimaryContainer: isDark
          ? AppColors.primaryLight
          : AppColors.primaryDark,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.secondaryTint(p.brightness),
      onSecondaryContainer: isDark
          ? AppColors.secondaryLight
          : AppColors.secondaryDark,
      error: AppColors.error,
      onError: AppColors.white,
      errorContainer: AppColors.errorTint(p.brightness),
      onErrorContainer: isDark ? AppColors.errorLight : AppColors.error,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surfaceMuted,
      surfaceContainer: p.surfaceMuted,
      outline: p.border,
      outlineVariant: p.divider,
      // No shadows anywhere (Ahmed): scheme shadow stays clear.
      shadow: AppColors.transparent,
      scrim: AppColors.black,
      inverseSurface: p.textPrimary,
      onInverseSurface: p.surface,
      inversePrimary: AppColors.primaryLight,
    );

    final textTheme = AppTextStyles.build(p.textPrimary, p.textSecondary);

    OutlineInputBorder border(Color color, [double width = 1.2]) =>
        OutlineInputBorder(
          borderRadius: AppRadius.borderLg,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      fontFamily: AppTextStyles.fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: p.background,
      splashFactory: InkRipple.splashFactory,

      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: AppColors.transparent,
        centerTitle: true,
        toolbarHeight: 64,
        titleTextStyle: textTheme.headlineSmall,
        iconTheme: IconThemeData(color: p.textPrimary, size: 24),
      ),

      // Primary CTA — solid brand orange with crisp white label.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          // Ahmed's rule system-wide: a save button is flat grey
          // while disabled (nothing to save yet) and turns brand
          // orange only once the form is filled/changed.
          disabledBackgroundColor: isDark
              ? const Color(0xFF35363B)
              : const Color(0xFFD8DADE),
          disabledForegroundColor: p.textSecondary,
          elevation: 0,
          shadowColor: AppColors.transparent,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // Secondary action — refined teal outline with high-contrast label.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark
              ? AppColors.secondaryLight
              : AppColors.secondaryDark,
          disabledForegroundColor: p.textHint,
          elevation: 0,
          shadowColor: AppColors.transparent,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          side: const BorderSide(color: AppColors.secondary, width: 1.5),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          textStyle: textTheme.labelLarge,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          elevation: 0,
          shadowColor: AppColors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.titleSmall?.copyWith(color: AppColors.primary),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.secondary,
          foregroundColor: AppColors.onSecondary,
          disabledBackgroundColor: isDark
              ? const Color(0xFF35363B)
              : const Color(0xFFD8DADE),
          disabledForegroundColor: p.textSecondary,
          elevation: 0,
          shadowColor: AppColors.transparent,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          textStyle: textTheme.labelLarge,
        ),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        disabledElevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        isDense: false,
        contentPadding: AppSpacing.fieldContentPadding,
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.textHint),
        labelStyle: textTheme.titleSmall,
        floatingLabelStyle: textTheme.titleSmall?.copyWith(
          color: AppColors.primary,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.error),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
        border: border(p.border),
        enabledBorder: border(p.border),
        focusedBorder: border(AppColors.primary, 1.6),
        errorBorder: border(AppColors.error),
        focusedErrorBorder: border(AppColors.error, 1.6),
        disabledBorder: border(p.divider),
      ),

      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderXl,
          side: BorderSide(color: p.divider, width: 1),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderXl,
          side: BorderSide(color: p.divider),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.textPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.surface),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
      ),

      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        shadowColor: AppColors.transparent,
        selectedShadowColor: AppColors.transparent,
        backgroundColor: p.surfaceMuted,
        selectedColor: AppColors.primaryTint(p.brightness),
        checkmarkColor: AppColors.primary,
        labelStyle: textTheme.labelMedium,
        side: BorderSide(color: p.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderPill),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.white),
        side: BorderSide(color: p.borderStrong, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXs),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : p.textSecondary,
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.white
              : p.surface,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.secondary
              : p.surfaceMuted,
        ),
        trackOutlineColor: WidgetStatePropertyAll(p.border),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.primaryTint(p.brightness),
        circularTrackColor: AppColors.primaryTint(p.brightness),
      ),

      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),

      iconTheme: IconThemeData(color: p.textPrimary, size: 24),

      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: AppColors.primaryTint(p.brightness),
        elevation: 0,
        shadowColor: AppColors.transparent,
        height: 72,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : p.textSecondary,
          ),
        ),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: p.textSecondary,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelMedium,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: p.divider,
      ),

      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: textTheme.bodyLarge,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: p.surface,
          contentPadding: AppSpacing.fieldContentPadding,
          border: border(p.border),
          enabledBorder: border(p.border),
          focusedBorder: border(AppColors.primary, 1.6),
        ),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.surface),
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(AppColors.transparent),
          side: WidgetStatePropertyAll(BorderSide(color: p.divider)),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          ),
        ),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderMd,
          side: BorderSide(color: p.divider),
        ),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          elevation: 0,
          shadowColor: AppColors.transparent,
          side: BorderSide(color: p.border),
        ),
      ),

      drawerTheme: DrawerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
      ),

      // Remaining Material surfaces that carry a shadow by
      // default — all flat, separated by borders instead.
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.surface),
          surfaceTintColor: const WidgetStatePropertyAll(AppColors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(AppColors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadius.borderMd,
              side: BorderSide(color: p.border),
            ),
          ),
        ),
      ),

      bottomAppBarTheme: BottomAppBarThemeData(
        color: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shadowColor: AppColors.transparent,
      ),

      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(p.surface),
        surfaceTintColor: const WidgetStatePropertyAll(AppColors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(AppColors.transparent),
      ),

      searchViewTheme: SearchViewThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
      ),

      datePickerTheme: DatePickerThemeData(
        elevation: 0,
        shadowColor: AppColors.transparent,
        backgroundColor: p.surface,
        headerBackgroundColor: AppColors.primary,
        headerForegroundColor: AppColors.onPrimary,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXl),
      ),
    );
  }
}

class _Palette {
  const _Palette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.border,
    required this.borderStrong,
    required this.divider,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color border;
  final Color borderStrong;
  final Color divider;

  static const _Palette light = _Palette(
    brightness: Brightness.light,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textHint: AppColors.textHint,
    border: AppColors.border,
    borderStrong: AppColors.borderStrong,
    divider: AppColors.divider,
  );

  static const _Palette dark = _Palette(
    brightness: Brightness.dark,
    background: AppColors.backgroundDark,
    surface: AppColors.surfaceDark,
    surfaceMuted: AppColors.surfaceMutedDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textHint: AppColors.textSecondaryDark,
    border: AppColors.borderDark,
    borderStrong: AppColors.borderDark,
    divider: AppColors.dividerDark,
  );
}
