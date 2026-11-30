import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Horizontal stepper from the approved design («طلب شحنة جديدة»):
/// numbered circles joined by a line: completed steps are filled
/// turquoise with a white check, the current step is filled orange,
/// upcoming steps are light grey, and the segment right after the
/// current step is half orange — the designs' progress language.
class StepProgressIndicator extends StatelessWidget {
  const StepProgressIndicator({
    super.key,
    required this.steps,
    required this.currentStep,
    this.numbers,
  });

  final List<String> steps;

  /// Explicit numbers to show inside the circles, when the design's
  /// numbering is not positional. Defaults to 1..n.
  final List<int>? numbers;

  /// Zero-based index of the active step.
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: i <= currentStep
                    ? Container(height: 3, color: AppColors.secondary)
                    : i == currentStep + 1
                    ? Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 3,
                              color: AppColors.primary,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 3,
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ],
                      )
                    : Container(
                        height: 3,
                        color: theme.colorScheme.outlineVariant,
                      ),
              ),
            ),
          _StepNode(
            index: numbers?[i] ?? i + 1,
            label: steps[i],
            state: i < currentStep
                ? _StepState.done
                : i == currentStep
                ? _StepState.current
                : _StepState.upcoming,
          ),
        ],
      ],
    );
  }
}

enum _StepState { done, current, upcoming }

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.index,
    required this.label,
    required this.state,
  });
  final int index;
  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg, border) = switch (state) {
      _StepState.current => (
        AppColors.primary,
        AppColors.white,
        AppColors.primary,
      ),
      _StepState.done => (
        AppColors.secondary,
        AppColors.white,
        AppColors.secondary,
      ),
      _StepState.upcoming => (
        theme.colorScheme.surfaceContainerLow,
        theme.colorScheme.onSurfaceVariant,
        theme.colorScheme.surfaceContainerLow,
      ),
    };
    return SizedBox(
      width: 70,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 1.5),
            ),
            alignment: Alignment.center,
            child: state == _StepState.done
                ? Icon(Icons.check, size: 16, color: fg)
                : Text(
                    '$index',
                    style: theme.textTheme.labelMedium?.copyWith(color: fg),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: theme.textTheme.labelMedium?.copyWith(
                color: state == _StepState.current
                    ? AppColors.primary
                    : state == _StepState.done
                    ? AppColors.secondary
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: state == _StepState.current
                    ? FontWeight.w800
                    : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
