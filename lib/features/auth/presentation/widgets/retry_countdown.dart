import 'dart:async';

import 'package:flutter/widgets.dart';

/// Live per-second countdown for a backend rate-limit block
/// (HTTP 429) on a screen that owns its submit state locally —
/// the forgot-password screen. (Login counts down in AuthCubit,
/// so its block survives leaving and returning to the screen.)
///
/// While [retryBlocked] the screen keeps its submit button
/// disabled and grey, labelled «حاول بعد X ثانية» with X
/// ticking down every second; at zero [onFinished] runs and
/// the button re-enables.
mixin RetryCountdownMixin<T extends StatefulWidget> on State<T> {
  Timer? _retryTimer;
  int _retrySecondsLeft = 0;

  int get retrySecondsLeft => _retrySecondsLeft;
  bool get retryBlocked => _retrySecondsLeft > 0;

  /// Starts (or restarts) the countdown from the backend's
  /// [seconds]. Null / non-positive means no block was told,
  /// so nothing is counted and the button stays enabled.
  void startRetryCountdown(int? seconds, {VoidCallback? onFinished}) {
    _retryTimer?.cancel();
    if (seconds == null || seconds <= 0) {
      if (_retrySecondsLeft != 0) {
        setState(() => _retrySecondsLeft = 0);
      }
      return;
    }
    setState(() => _retrySecondsLeft = seconds);
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = _retrySecondsLeft - 1;
      setState(() => _retrySecondsLeft = left < 0 ? 0 : left);
      if (left <= 0) {
        timer.cancel();
        onFinished?.call();
      }
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }
}
