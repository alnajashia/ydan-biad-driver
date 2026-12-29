import 'package:flutter/material.dart';

/// Info icon placed at the left side of a card (Ahmed, 2026-12-29):
/// detailed explanations are never written under a card or title —
/// when an explanation is needed, this icon opens it in a dialog.
class InfoIconButton extends StatelessWidget {
  const InfoIconButton({
    super.key,
    required this.title,
    required this.body,
    this.tooltip = 'شرح',
    this.okLabel = 'حسناً',
  });

  final String title;
  final String body;
  final String tooltip;
  final String okLabel;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.info_outline),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(okLabel),
            ),
          ],
        ),
      ),
    );
  }
}
