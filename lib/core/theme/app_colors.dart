import 'package:flutter/material.dart';

/// Refined brand palette of «يداً بيد» — high-contrast, accessible,
/// and harmonized across both Light and Dark themes.
///
/// Primary: vibrant deep orange `#F05A1A` (strong contrast with white).
/// Secondary: refined deep teal `#0D9488` (WCAG-friendly with white).
abstract final class AppColors {
  // Brand — Primary (Refined Vibrant Orange)
  static const Color primary = Color(0xFFF05A1A);
  static const Color primaryDark = Color(0xFFC8430A);
  static const Color primaryLight = Color(0xFFFFF1EA);
  static const Color primaryLightDark = Color(0xFF331D13);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Brand — Secondary (Deep Modern Teal)
  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryDark = Color(0xFF0F766E);
  static const Color secondaryLight = Color(0xFFE6F7F5);
  static const Color secondaryLightDark = Color(0xFF112E2B);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // Light surfaces & text (crisp off-white canvas + pure white cards)
  static const Color background = Color(0xFFF5F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF0F6);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFE2E5EC);
  static const Color borderStrong = Color(0xFFCBD2DF);
  static const Color divider = Color(0xFFECEFF4);

  // Dark surfaces & text — near-black canvas restored from Ahmed's
  // reference screenshot (2026-12-29): background #101116, cards
  // #191C25. Muted/border steps stay close so surfaces read as
  // black, not light grey.
  static const Color backgroundDark = Color(0xFF101116);
  static const Color surfaceDark = Color(0xFF191C25);
  static const Color surfaceMutedDark = Color(0xFF222633);
  static const Color textPrimaryDark = Color(0xFFF9FAFB);
  static const Color textSecondaryDark = Color(0xFFA8B0C2);
  static const Color borderDark = Color(0xFF2C3244);
  static const Color dividerDark = Color(0xFF242938);

  // Semantic — High-contrast foreground + soft tint pairs
  static const Color success = Color(0xFF15803D);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color successLightDark = Color(0xFF102B1D);

  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color errorLightDark = Color(0xFF331618);

  static const Color warning = Color(0xFFB45309);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color warningLightDark = Color(0xFF2E220D);

  static const Color info = Color(0xFF1D4ED8);
  static const Color infoLight = Color(0xFFDBEAFE);
  static const Color infoLightDark = Color(0xFF14233C);

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  // Brightness-aware tint helpers (keep tinted badges/chips readable in Dark Mode)
  static Color primaryTint(Brightness brightness) =>
      brightness == Brightness.dark ? primaryLightDark : primaryLight;

  static Color secondaryTint(Brightness brightness) =>
      brightness == Brightness.dark ? secondaryLightDark : secondaryLight;

  static Color successTint(Brightness brightness) =>
      brightness == Brightness.dark ? successLightDark : successLight;

  static Color warningTint(Brightness brightness) =>
      brightness == Brightness.dark ? warningLightDark : warningLight;

  static Color errorTint(Brightness brightness) =>
      brightness == Brightness.dark ? errorLightDark : errorLight;

  static Color infoTint(Brightness brightness) =>
      brightness == Brightness.dark ? infoLightDark : infoLight;
}
