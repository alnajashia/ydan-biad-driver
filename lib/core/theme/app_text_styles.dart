import 'package:flutter/material.dart';

/// Almarai type scale calibrated for crisp, comfortable Arabic & English
/// mobile readability (clear visual hierarchy: 24sp display/greeting,
/// 18-20sp section/page titles, 15-16sp body/card labels, 12.5-13sp
/// captions & nav labels — never microscopic).
///
/// Bundled Almarai weights: 300 Light, 400 Regular, 700 Bold, 800 ExtraBold.
abstract final class AppTextStyles {
  static const String fontFamily = 'Almarai';

  static TextTheme build(Color primary, Color secondary) {
    TextStyle s(
      double size,
      FontWeight weight, {
      Color? color,
      double height = 1.45,
      double? letterSpacing,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? primary,
      height: height,
      letterSpacing: letterSpacing,
    );

    return TextTheme(
      displayLarge: s(32, FontWeight.w800, height: 1.25),
      displayMedium: s(28, FontWeight.w800, height: 1.3),
      displaySmall: s(24, FontWeight.w800, height: 1.3),
      headlineLarge: s(24, FontWeight.w800, height: 1.35),
      headlineMedium: s(21, FontWeight.w800, height: 1.35),
      headlineSmall: s(19, FontWeight.w700, height: 1.35),
      titleLarge: s(18, FontWeight.w700, height: 1.4),
      titleMedium: s(16, FontWeight.w700, height: 1.4),
      titleSmall: s(14, FontWeight.w700, height: 1.4),
      bodyLarge: s(15, FontWeight.w400, height: 1.55),
      bodyMedium: s(14, FontWeight.w400, height: 1.5, color: secondary),
      bodySmall: s(12.5, FontWeight.w400, height: 1.45, color: secondary),
      labelLarge: s(15.5, FontWeight.w700, height: 1.25),
      labelMedium: s(13, FontWeight.w700, height: 1.25),
      labelSmall: s(12, FontWeight.w700, height: 1.2, color: secondary),
    );
  }
}
