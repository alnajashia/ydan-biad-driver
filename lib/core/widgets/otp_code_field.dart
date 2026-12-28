import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Jaib-style one-time-code entry, adapted to the «يداً بيد» brand:
/// one square box per digit (orange focus ring, soft orange fill
/// once a digit lands, error-red ring when [errorText] is set),
/// working the same in light and dark mode through the theme.
///
/// Behaviour:
/// - typing a digit fills the box and advances to the next one;
/// - backspace on an empty box steps back and clears that digit;
/// - pasting (or SMS autofill) a whole code into any box spreads
///   the digits across the boxes from that box on;
/// - Arabic-Indic digits (٠١٢٣…) are accepted and normalised;
/// - inside an [AlertDialog] wrap it in a [SizedBox] with an
///   explicit width (the dialog measures intrinsic width, which a
///   [LayoutBuilder] cannot answer);
/// - the whole code is mirrored into [controller] (when given) so
///   callers keep reading one plain string, and an external change
///   to [controller] (prefill / clear) repaints the boxes.
class OtpCodeField extends StatefulWidget {
  const OtpCodeField({
    super.key,
    this.controller,
    this.length = 6,
    this.label,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onCompleted,
  });

  /// Holds the whole code as one string. Owned by the caller.
  final TextEditingController? controller;

  /// Number of digit boxes.
  final int length;

  /// Bold label above the boxes, like [AppTextField]'s.
  final String? label;

  /// Plain-language error shown under the boxes; also turns every
  /// box border red.
  final String? errorText;

  final bool enabled;
  final bool autofocus;

  /// Called with the whole code after every edit.
  final ValueChanged<String>? onChanged;

  /// Called once the last empty box is filled (typing or paste).
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<OtpCodeField> {
  late final List<TextEditingController> _boxes;
  late final List<FocusNode> _focusNodes;

  /// True while we write into the caller's controller ourselves, so
  /// its listener does not echo the same value back into the boxes.
  bool _syncingOut = false;

  /// Whether the code was already complete before the current edit,
  /// so [OtpCodeField.onCompleted] fires only on the completing edit.
  bool _wasComplete = false;

  String get _code => _boxes.map((box) => box.text).join();

  @override
  void initState() {
    super.initState();
    final initial = _digitsOnly(widget.controller?.text ?? '');
    _boxes = List.generate(
      widget.length,
      (i) => TextEditingController(text: i < initial.length ? initial[i] : ''),
    );
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
    widget.controller?.addListener(_syncFromController);
    _wasComplete = _code.length == widget.length;
  }

  @override
  void didUpdateWidget(OtpCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_syncFromController);
      widget.controller?.addListener(_syncFromController);
      _syncFromController();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_syncFromController);
    for (final box in _boxes) {
      box.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  /// External prefill/clear: repaint the boxes from the controller.
  void _syncFromController() {
    if (_syncingOut) return;
    final digits = _digitsOnly(widget.controller?.text ?? '');
    if (digits == _code) return;
    setState(() {
      for (var i = 0; i < _boxes.length; i++) {
        _boxes[i].text = i < digits.length ? digits[i] : '';
      }
    });
    _wasComplete = _code.length == widget.length;
  }

  void _publish() {
    final code = _code;
    final wasComplete = _wasComplete;
    _wasComplete = code.length == widget.length;
    final controller = widget.controller;
    if (controller != null && controller.text != code) {
      _syncingOut = true;
      controller.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(offset: code.length),
      );
      _syncingOut = false;
    }
    widget.onChanged?.call(code);
    if (!wasComplete && code.length == widget.length) {
      widget.onCompleted?.call(code);
    }
  }

  void _onBoxChanged(int index, String raw) {
    final digits = _digitsOnly(raw);
    if (digits.isEmpty) {
      // The digit was deleted; stay in this box.
      setState(() => _boxes[index].text = '');
      _publish();
      return;
    }
    // One typed digit, or a pasted/autofilled run of digits spread
    // from this box onward.
    setState(() {
      for (var offset = 0; offset < digits.length; offset++) {
        final target = index + offset;
        if (target >= _boxes.length) break;
        _boxes[target].text = digits[offset];
      }
    });
    final next = index + digits.length;
    if (next < _boxes.length) {
      _focusNodes[next].requestFocus();
    } else {
      // Code full: drop the keyboard so the confirm button is clear.
      _focusNodes[index].unfocus();
    }
    _publish();
  }

  KeyEventResult _onKeyEvent(int index, FocusNode node, KeyEvent event) {
    final isBackspace =
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace;
    if (!isBackspace) return KeyEventResult.ignored;
    if (_boxes[index].text.isNotEmpty || index == 0) {
      return KeyEventResult.ignored;
    }
    // Backspace on an empty box: step back and clear that digit.
    setState(() => _boxes[index - 1].text = '');
    _focusNodes[index - 1].requestFocus();
    _publish();
    return KeyEventResult.handled;
  }

  /// Western digits only, converting Arabic-Indic (٠-٩) and Eastern
  /// Arabic (۰-۹) digits so a code typed or pasted in either form
  /// still lands in the boxes.
  static String _digitsOnly(String raw) {
    final buffer = StringBuffer();
    for (final unit in raw.codeUnits) {
      if (unit >= 0x30 && unit <= 0x39) {
        buffer.writeCharCode(unit);
      } else if (unit >= 0x660 && unit <= 0x669) {
        buffer.writeCharCode(0x30 + unit - 0x660);
      } else if (unit >= 0x6F0 && unit <= 0x6F9) {
        buffer.writeCharCode(0x30 + unit - 0x6F0);
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasError = widget.errorText != null;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: AppRadius.borderMd,
      borderSide: BorderSide(color: color, width: width),
    );

    Widget box(int index, double size) {
      final filled = _boxes[index].text.isNotEmpty;
      final fillColor = !widget.enabled
          ? theme.colorScheme.surfaceContainerLow
          : filled
          ? (isDark
                ? AppColors.primary.withValues(alpha: 0.18)
                : AppColors.primaryLight)
          : theme.colorScheme.surface;
      return SizedBox(
        width: size,
        height: size,
        child: Focus(
          onKeyEvent: (node, event) => _onKeyEvent(index, node, event),
          child: Semantics(
            textField: true,
            label: 'الرقم ${index + 1} من ${widget.length}',
            child: TextField(
              controller: _boxes[index],
              focusNode: _focusNodes[index],
              enabled: widget.enabled,
              autofocus: widget.autofocus && index == 0,
              keyboardType: TextInputType.number,
              textInputAction: index == widget.length - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              cursorColor: AppColors.primary,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: widget.enabled
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant,
              ),
              autofillHints: index == 0
                  ? const [AutofillHints.oneTimeCode]
                  : null,
              decoration: InputDecoration(
                filled: true,
                fillColor: fillColor,
                contentPadding: EdgeInsets.zero,
                counterText: '',
                border: border(
                  hasError ? AppColors.error : theme.colorScheme.outline,
                  1.2,
                ),
                enabledBorder: border(
                  hasError
                      ? AppColors.error
                      : filled
                      ? AppColors.secondary
                      : theme.colorScheme.outline,
                  filled ? 1.5 : 1.2,
                ),
                focusedBorder: border(
                  hasError ? AppColors.error : AppColors.primary,
                  2,
                ),
                disabledBorder: border(theme.colorScheme.outlineVariant, 1.2),
              ),
              onTap: () {
                // Select the existing digit so typing replaces it.
                final box = _boxes[index];
                if (box.text.isNotEmpty) {
                  box.selection = TextSelection(
                    baseOffset: 0,
                    extentOffset: box.text.length,
                  );
                }
              },
              onChanged: (value) => _onBoxChanged(index, value),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
        ],
        Directionality(
          textDirection: TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = AppSpacing.sm;
              final available = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : widget.length * 56.0 + (widget.length - 1) * gap;
              final size =
                  ((available - (widget.length - 1) * gap) / widget.length)
                      .clamp(40.0, 56.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    box(i, size),
                  ],
                ],
              );
            },
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.errorText!,
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}
