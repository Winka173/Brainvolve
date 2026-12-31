import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'feedback_audio.dart';

/// Player preference for vibration, separate from sound. Defaults on; the
/// platform still skips haptics when the system setting is off.
final hapticsEnabled = ValueNotifier<bool>(true);

/// Uses Lexend, a font designed for easier reading, instead of the brand font.
final readableFont = ValueNotifier<bool>(false);

/// System haptic patterns used for their documented meaning only: a
/// selection tick when choosing, a light tap for a right answer and a
/// firmer one for a miss, each tied to a visible change on screen.
abstract final class Haptics {
  static void selection() {
    if (hapticsEnabled.value) HapticFeedback.selectionClick();
  }

  /// A short flutter of three light taps for a personal best.
  /// Taps are spaced by frames rather than timers.
  static void celebrate() {
    if (!hapticsEnabled.value) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      FeedbackAudio.richHaptic().then((played) {
        if (!played) _tapPattern();
      });
      return;
    }
    _tapPattern();
  }

  static void _tapPattern() {
    void tap(int left, int frames) {
      if (frames == 0) {
        HapticFeedback.lightImpact();
        if (left > 1) tap(left - 1, 4);
        return;
      }
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => tap(left, frames - 1),
      );
      SchedulerBinding.instance.scheduleFrame();
    }

    tap(3, 0);
  }

  /// Only phones and tablets vibrate; elsewhere the setting is left out.
  static bool get available =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Android uses the system's CONFIRM/REJECT feedback when available.
  static void success() => _action('confirm', HapticFeedback.lightImpact);

  static void miss() => _action('reject', HapticFeedback.mediumImpact);

  static Future<void> _action(
    String kind,
    Future<void> Function() fallback,
  ) async {
    if (!hapticsEnabled.value) return;
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        await FeedbackAudio.haptic(kind)) {
      return;
    }
    await fallback();
  }
}
