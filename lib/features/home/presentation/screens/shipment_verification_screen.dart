import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/shipment_item.dart';
import '../widgets/home_chrome.dart';

/// «التحقق من الشحنات» as a pushed screen (from «بدء» on the trip
/// details): back arrow + title, no bottom navigation.
class ShipmentVerificationScreen extends StatelessWidget {
  const ShipmentVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: homeAppBar(context, 'التحقق من الشحنات'),
      body: ShipmentVerificationBody(
        onCompleted: () {
          // Success confirmed — back to the home shell.
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }
}

/// The verification content itself, reused by
/// [ShipmentVerificationScreen] and by the «شحناتي» tab of the home
/// shell (where [onCompleted] simply resets the checks).
class ShipmentVerificationBody extends StatefulWidget {
  const ShipmentVerificationBody({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<ShipmentVerificationBody> createState() =>
      _ShipmentVerificationBodyState();
}

class _ShipmentVerificationBodyState extends State<ShipmentVerificationBody> {
  final Set<int> _checked = {};

  int get _total => ShipmentItem.sample.length;
  bool get _allChecked => _checked.length == _total;

  void _toggle(int index) {
    setState(() {
      if (!_checked.add(index)) _checked.remove(index);
    });
  }

  Future<void> _complete() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: AppColors.secondary,
          size: 44,
        ),
        title: const Text('تم التحقق من الشحنات وبدأت الرحلة'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(_checked.clear);
    widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              children: [
                Center(
                  child: Text(
                    ShipmentItem.taskCode,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Text(
                    'تم التحقق من ${_checked.length} من $_total',
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: ClipRRect(
                    borderRadius: AppRadius.borderPill,
                    child: LinearProgressIndicator(
                      value: _total == 0 ? 0 : _checked.length / _total,
                      minHeight: 9,
                      backgroundColor: theme.colorScheme.surfaceContainerLow,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Text(
                    'يرجى التحقق من جميع الشحنات المعلنة',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                for (var i = 0; i < ShipmentItem.sample.length; i++) ...[
                  _ShipmentCard(
                    index: i,
                    item: ShipmentItem.sample[i],
                    checked: _checked.contains(i),
                    onTap: () => _toggle(i),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: ElevatedButton(
              onPressed: _allChecked ? _complete : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor:
                    theme.colorScheme.surfaceContainerLow,
                disabledForegroundColor: theme.colorScheme.onSurfaceVariant,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('تم التحقق'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({
    required this.index,
    required this.item,
    required this.checked,
    required this.onTap,
  });

  final int index;
  final ShipmentItem item;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        HomeCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl,
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: checked
                      ? AppColors.secondary
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Icon(
                  Icons.sports_esports,
                  size: 30,
                  color: checked
                      ? AppColors.white
                      : theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(item.subtitle, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: checked ? AppColors.secondary : null,
                  border: checked
                      ? null
                      : Border.all(
                          color: theme.colorScheme.onSurfaceVariant,
                          width: 1.5,
                        ),
                ),
                child: checked
                    ? const Icon(
                        Icons.check,
                        size: 18,
                        color: AppColors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          child: IndexTab(index: index + 1),
        ),
      ],
    );
  }
}
