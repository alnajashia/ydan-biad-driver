import 'package:flutter/material.dart';

/// Almarai type scale, sized for phones (compact: body 13-14,
/// titles 13-18). Weights available in the bundled font:
/// 300 Light, 400 Regular, 700 Bold, 800 ExtraBold.
/// Build the scale per brightness via [AppTextStyles.light]/[.dark];
/// in widgets prefer `Theme.of(context).textTheme`.
abstract final class AppTextStyles {
  static const String fontFamily = 'Almarai';

  static TextTheme build(Color primary, Color secondary) {
    TextStyle s(
      double size,
      FontWeight weight, {
      Color? color,
      double height = 1.45,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? primary,
      height: height,
    );

    return TextTheme(
      displayLarge: s(26, FontWeight.w800, height: 1.3),
      displayMedium: s(23, FontWeight.w800, height: 1.35),
      headlineLarge: s(19, FontWeight.w800),
      headlineMedium: s(17, FontWeight.w700),
      headlineSmall: s(16, FontWeight.w700),
      titleLarge: s(15, FontWeight.w700),
      titleMedium: s(14, FontWeight.w700),
      titleSmall: s(12, FontWeight.w700),
      bodyLarge: s(13, FontWeight.w400, height: 1.5),
      bodyMedium: s(12, FontWeight.w400, height: 1.5, color: secondary),
      bodySmall: s(10, FontWeight.w400, height: 1.45, color: secondary),
      labelLarge: s(13, FontWeight.w700, height: 1.2),
      labelMedium: s(11, FontWeight.w700, height: 1.2),
      labelSmall: s(10, FontWeight.w700, height: 1.2, color: secondary),
    );
  }
}
