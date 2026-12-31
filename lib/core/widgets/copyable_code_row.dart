import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// One labelled code with a copy icon (customer design, Ahmed
/// 2026-12-30): tapping the icon copies only the code and
/// confirms with «تم نسخ الرمز»; it never triggers the
/// surrounding card.
class CopyableCodeRow extends StatelessWidget {
  const CopyableCodeRow({super.key, required this.label, required this.code});

  final String label;
  final String code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Plain row, no card (Ahmed, 2026-12-30): the label/code
    // text with only a copy icon beside it.
    // Icon immediately beside the code, never pushed to the
    // far edge by an expanding text.
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '$label: $code',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: 1.5,
                ),
                textDirection: TextDirection.rtl,
                maxLines: 1,
              ),
            ),
          ),
          CopyCodeIcon(code: code),
        ],
      ),
    );
  }
}

/// Only the copy icon (Ahmed, 2026-12-30), placed beside a
/// code; copies the code alone and confirms «تم نسخ الرمز».
class CopyCodeIcon extends StatelessWidget {
  const CopyCodeIcon({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.copy_outlined, size: 18),
      color: AppColors.secondary,
      tooltip: 'نسخ الرمز',
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: code));
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('تم نسخ الرمز')));
        }
      },
    );
  }
}
