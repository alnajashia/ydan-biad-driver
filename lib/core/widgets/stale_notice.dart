import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Offline stale notice: shown above cached content when the
/// live call failed and the last fetched copy is on screen.
/// Names the last live update so the driver knows how old the
/// data is; no workflow explanation beyond that fact.
class StaleNotice extends StatelessWidget {
  const StaleNotice({super.key, this.fetchedAt});

  /// When the cached copy was last fetched live, if known.
  final DateTime? fetchedAt;

  String get _text {
    final at = fetchedAt;
    if (at == null) return 'غير متصل بالإنترنت — بيانات محفوظة';
    String two(int n) => n.toString().padLeft(2, '0');
    final when =
        '${two(at.day)}/${two(at.month)}/${at.year} '
        '${two(at.hour)}:${two(at.minute)}';
    return 'غير متصل بالإنترنت — آخر تحديث $when';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: AppRadius.borderMd,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              _text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
