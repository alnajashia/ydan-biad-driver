import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The one shared eye toggle used by EVERY obscured field
/// (customer design): an [IconButton] flipping between
/// visibility / visibility_off — outlined, grey while hidden,
/// brand orange while shown — with an Arabic tooltip.
class PasswordVisibilityToggle extends StatelessWidget {
  const PasswordVisibilityToggle({
    super.key,
    required this.obscured,
    required this.onToggle,
    this.enabled = true,
    this.showTooltip = 'إظهار كلمة المرور',
    this.hideTooltip = 'إخفاء كلمة المرور',
  });

  /// True while the text is hidden (dots shown).
  final bool obscured;
  final VoidCallback onToggle;
  final bool enabled;
  final String showTooltip;
  final String hideTooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        color: obscured
            ? Theme.of(context).colorScheme.onSurfaceVariant
            : AppColors.primary,
      ),
      tooltip: obscured ? showTooltip : hideTooltip,
      onPressed: enabled ? onToggle : null,
    );
  }
}
