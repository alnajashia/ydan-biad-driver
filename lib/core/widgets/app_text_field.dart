import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_spacing.dart';

/// Label-above-field text input, exactly like the approved design:
/// bold label over a white, radius-12 field with a soft border that
/// turns orange on focus. Validation errors render under the field.
///
/// Password fields need no extra wiring: pass `obscureText: true` and
/// the field starts obscured with an eye toggle in the suffix that
/// shows/hides the text. Every current and future password field
/// (login, change password, …) gets the eye automatically.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.onTap,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final IconData? prefixIcon;

  /// Extra suffix widget. On a password field it is shown next to the
  /// eye toggle, never instead of it.
  final Widget? suffixIcon;

  /// True for password fields: starts obscured and shows the eye
  /// toggle that flips visibility.
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final int maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool autofocus;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured = widget.obscureText;

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow the caller only when it actually changes the flag; a plain
    // rebuild must not undo the user's eye toggle.
    if (widget.obscureText != oldWidget.obscureText) {
      _obscured = widget.obscureText;
    }
  }

  Widget? _buildSuffix() {
    if (!widget.obscureText) return widget.suffixIcon;
    final eye = IconButton(
      tooltip: _obscured ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
      icon: Icon(_obscured ? Icons.visibility_off : Icons.visibility),
      onPressed: widget.enabled
          ? () => setState(() => _obscured = !_obscured)
          : null,
    );
    if (widget.suffixIcon == null) return eye;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [widget.suffixIcon!, eye],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          obscureText: _obscured,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          // Obscured text is single-line by definition.
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          onTap: widget.onTap,
          autofocus: widget.autofocus,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefixIcon == null
                ? null
                : Icon(widget.prefixIcon),
            suffixIcon: _buildSuffix(),
            counterText: '',
          ),
        ),
      ],
    );
  }
}
