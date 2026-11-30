import 'package:flutter/material.dart';

/// Brand palette of «يداً بيد», sampled pixel-exact from the approved
/// design (shipment-request screen):
/// primary orange `#FD5C01` (filled CTA, active step) and
/// turquoise `#21C7B1` (outlined secondary action).
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFFFD5C01);
  static const Color primaryDark = Color(0xFFD94E00);
  static const Color primaryLight = Color(0xFFFFE9DB);
  static const Color onPrimary = Color(0xFFFFFFFF);

  static const Color secondary = Color(0xFF21C7B1);
  static const Color secondaryDark = Color(0xFF149E8B);
  static const Color secondaryLight = Color(0xFFDFF7F3);
  static const Color onSecondary = Color(0xFFFFFFFF);

  // Light surfaces & text
  static const Color background = Color(0xFFF7F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEFF0F5);
  static const Color textPrimary = Color(0xFF191A1C);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFD8DADE);
  static const Color borderStrong = Color(0xFF3A3B3F);
  static const Color divider = Color(0xFFECEEF0);

  // Dark surfaces & text
  static const Color backgroundDark = Color(0xFF121315);
  static const Color surfaceDark = Color(0xFF1C1D20);
  static const Color surfaceMutedDark = Color(0xFF26272B);
  static const Color textPrimaryDark = Color(0xFFF5F5F4);
  static const Color textSecondaryDark = Color(0xFFA7ABB3);
  static const Color borderDark = Color(0xFF35363B);
  static const Color dividerDark = Color(0xFF2A2B2F);

  // Semantic
  static const Color success = Color(0xFF1F9D66);
  static const Color successLight = Color(0xFFE2F4EB);
  static const Color error = Color(0xFFE5484D);
  static const Color errorLight = Color(0xFFFCE8E9);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3D8);
  static const Color info = Color(0xFF2563EB);
  static const Color infoLight = Color(0xFFE3EBFC);

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);
}
