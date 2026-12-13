import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

  static void success() {
    if (hapticsEnabled.value) HapticFeedback.lightImpact();
  }

  static void miss() {
    if (hapticsEnabled.value) HapticFeedback.mediumImpact();
  }
}
