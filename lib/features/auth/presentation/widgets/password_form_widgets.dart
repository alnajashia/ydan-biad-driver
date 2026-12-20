import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_lottie.dart';

/// Shared pieces of the password screens (forgot / change):
/// the inline error + info banners and the success dialog, so both
/// screens speak with one voice.

/// A full-width message banner: error container colours for
/// failures, primary container for neutral information (e.g.
/// «تم إرسال رمز التحقق»).
class PasswordMessageBanner extends StatelessWidget {
  const PasswordMessageBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isError
            ? context.colors.errorContainer
            : context.colors.primaryContainer,
        borderRadius: AppRadius.borderMd,
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: context.textTheme.bodyMedium?.copyWith(
          color: isError
              ? context.colors.onErrorContainer
              : context.colors.onPrimaryContainer,
        ),
      ),
    );
  }
}

/// Shows the success dialog and, once the user acknowledges it,
/// pops the password screen back to where it was opened from
/// (login for a reset, profile for a change).
Future<void> showPasswordSuccessAndPop(
  BuildContext context, {
  required String title,
  required String message,
  required String okLabel,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      icon: const AppLottie(
        asset: AppLottieAssets.successConfirmation,
        size: 96,
        repeat: false,
      ),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(okLabel),
        ),
      ],
    ),
  );
  if (context.mounted) Navigator.of(context).pop();
}
