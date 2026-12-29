import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';

/// «تعليق» confirmation with an optional reason. Returns the
/// reason text (empty when the carrier gave none) on confirm,
/// or `null` when he backs out. No workflow explanation text —
/// title, reason field, actions only.
Future<String?> showHoldReasonDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _HoldReasonDialog(),
  );
}

class _HoldReasonDialog extends StatefulWidget {
  const _HoldReasonDialog();

  @override
  State<_HoldReasonDialog> createState() => _HoldReasonDialogState();
}

class _HoldReasonDialogState extends State<_HoldReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xxl,
      ),
      title: const Text('تعليق'),
      content: SizedBox(
        width: (MediaQuery.sizeOf(context).width - 80).clamp(240.0, 360.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'سبب التعليق (اختياري)',
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Single-press: AppButton disables itself from the
            // first tap until the pop settles.
            AppButton(
              label: 'تعليق',
              height: 52,
              onPressed: () =>
                  Navigator.of(context).pop(_controller.text.trim()),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              label: 'رجوع',
              height: 52,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
