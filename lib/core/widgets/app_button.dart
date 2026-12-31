import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, turquoise, text }

/// The app's button, matching the approved design:
/// [primary] solid orange («التالي»), [secondary] turquoise outline
/// («رجوع»), [turquoise] solid turquoise, [text] plain text action.
///
/// Double-submit guard: from the first tap until the [onPressed]
/// future settles the button disables itself and shows a spinner —
/// even when the caller forgets [isLoading] — so a rapid double tap
/// can never run the action twice. It re-enables when the action
/// finishes, including when it throws (the error still propagates to
/// the caller's own handling via the returned future's zone; callers
/// that need the error should handle it inside [onPressed] as before).
/// A caller-provided [isLoading] disables it the same way.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.showBusySpinner = true,
    this.expanded = true,
    this.height = 52,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.showBusySpinner = true,
    this.expanded = true,
    this.height = 52,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.turquoise({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.showBusySpinner = true,
    this.expanded = true,
    this.height = 52,
  }) : variant = AppButtonVariant.turquoise;

  final String label;
  final FutureOr<void> Function()? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;

  /// Set false for actions that open a dialog/screen: the button
  /// still disables until the future settles (no double push), but
  /// shows no spinner behind the modal.
  final bool showBusySpinner;
  final bool expanded;
  final double height;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _busy = false;

  Future<void> _handlePressed() async {
    if (_busy || widget.isLoading || widget.onPressed == null) return;
    // Claim synchronously, before any await, so a second tap in the
    // same frame is already locked out.
    _busy = true;
    try {
      final result = widget.onPressed!();
      if (result is Future<void>) {
        if (mounted) setState(() {});
        await result;
      }
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  bool get _iconAtEnd =>
      widget.icon == Icons.arrow_forward ||
      widget.icon == Icons.arrow_forward_rounded ||
      widget.icon == Icons.chevron_right;

  @override
  Widget build(BuildContext context) {
    final loading = widget.isLoading || _busy;
    final showSpinner = widget.isLoading || (_busy && widget.showBusySpinner);
    final effectiveOnPressed = loading || widget.onPressed == null
        ? null
        : _handlePressed;
    final child = showSpinner
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: widget.variant == AppButtonVariant.secondary
                  ? AppColors.secondary
                  : AppColors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Directional icons sit on the side they point
              // to (customer design): a forward arrow at the
              // END of the label, everything else at the start.
              if (widget.icon != null && !_iconAtEnd) ...[
                Icon(widget.icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.icon != null && _iconAtEnd) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(widget.icon, size: 20),
              ],
            ],
          );

    final size = Size(widget.expanded ? double.infinity : 0, widget.height);
    // Disabled because the form has nothing to save yet: flat grey
    // (theme). Disabled because an action is running: pale brand
    // colour, so the white spinner stays visible.
    final loadingStyle = loading
        ? (
            disabledBackgroundColor:
                (widget.variant == AppButtonVariant.turquoise
                        ? AppColors.secondary
                        : AppColors.primary)
                    .withValues(alpha: 0.45),
            disabledForegroundColor: AppColors.white,
          )
        : null;
    final button = switch (widget.variant) {
      AppButtonVariant.primary => ElevatedButton(
        onPressed: effectiveOnPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: size,
          disabledBackgroundColor: loadingStyle?.disabledBackgroundColor,
          disabledForegroundColor: loadingStyle?.disabledForegroundColor,
        ),
        child: child,
      ),
      AppButtonVariant.turquoise => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          minimumSize: size,
          disabledBackgroundColor: loadingStyle?.disabledBackgroundColor,
          disabledForegroundColor: loadingStyle?.disabledForegroundColor,
        ),
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: OutlinedButton.styleFrom(minimumSize: size),
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: effectiveOnPressed,
        child: child,
      ),
    };
    return widget.expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
