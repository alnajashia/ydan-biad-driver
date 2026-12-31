import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The customer app's search field: a 44-high rounded field
/// with the brand-orange search tile at the start, an optional
/// filter icon inside the field at the end, and a clear icon
/// while there is text to clear.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.controller,
    this.focusNode,
    this.onSubmitted,
    this.onClear,
    this.showClear = false,
    this.onFilter,
    this.filterActive = false,
    this.filterTooltip = 'تصفية',
  });

  final String hintText;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  /// Shows the clear icon and calls this (after clearing the
  /// controller, when one is given).
  final VoidCallback? onClear;
  final bool showClear;

  /// Optional filter icon inside the field (customer
  /// notifications style); orange while a filter is active.
  final VoidCallback? onFilter;
  final bool filterActive;
  final String filterTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget? suffix;
    if (showClear && onClear != null) {
      suffix = IconButton(
        icon: const Icon(Icons.clear, size: 20),
        tooltip: 'مسح البحث',
        onPressed: () {
          controller?.clear();
          onClear!();
        },
      );
    } else if (onFilter != null) {
      suffix = IconButton(
        icon: Icon(
          Icons.filter_list,
          size: 21,
          color: filterActive
              ? AppColors.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
        tooltip: filterTooltip,
        onPressed: onFilter,
      );
    }
    return SizedBox(
      height: 44,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        style: theme.textTheme.bodyMedium,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hintText,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          suffixIcon: suffix,
          prefixIcon: Padding(
            padding: const EdgeInsets.all(7),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: AppRadius.borderSm,
              ),
              child: const Icon(Icons.search, color: AppColors.white, size: 17),
            ),
          ),
        ),
      ),
    );
  }
}
