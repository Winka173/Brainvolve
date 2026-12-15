import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Calls [onShake] when the phone is shaken (Android and iOS only; other
/// platforms and devices without an accelerometer simply never fire). A
/// shake is two strong jolts within half a second; at most one per second.
class ShakeToUndo extends StatefulWidget {
  const ShakeToUndo({super.key, required this.onShake, required this.child});

  final VoidCallback? onShake;
  final Widget child;

  /// Whether shake detection may start (off in tests and on desktop/web).
  static bool enabled =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      !const bool.fromEnvironment('FLUTTER_TEST');

  @override
  State<ShakeToUndo> createState() => _ShakeToUndoState();
}

class _ShakeToUndoState extends State<ShakeToUndo> {
  StreamSubscription<UserAccelerometerEvent>? _sub;
  var _lastJolt = DateTime.fromMillisecondsSinceEpoch(0);
  var _lastShake = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    if (!ShakeToUndo.enabled) return;
    try {
      _sub = userAccelerometerEventStream().listen(
        _onEvent,
        onError: (Object _) => _sub?.cancel(),
        cancelOnError: true,
      );
    } on Object {
      _sub = null;
    }
  }

  void _onEvent(UserAccelerometerEvent e) {
    final force = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    if (force < 14) return;
    final now = DateTime.now();
    if (now.difference(_lastJolt).inMilliseconds < 500 &&
        now.difference(_lastShake).inMilliseconds > 1000) {
      _lastShake = now;
      widget.onShake?.call();
    }
    _lastJolt = now;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
