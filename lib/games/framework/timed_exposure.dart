import 'dart:async';

import 'package:flutter/widgets.dart';

/// Starts the exposure after its first rendered frame. The caller checkpoints
/// the concealed state when [hide] runs.
class TimedExposure extends StatefulWidget {
  const TimedExposure({
    super.key,
    required this.duration,
    required this.visible,
    required this.concealed,
    required this.hide,
  });

  final Duration duration;
  final Widget visible;
  final Widget concealed;
  final VoidCallback? hide;

  @override
  State<TimedExposure> createState() => _TimedExposureState();
}

class _TimedExposureState extends State<TimedExposure> {
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(widget.duration, () {
        setState(() => _visible = false);
        widget.hide?.call();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _visible ? widget.visible : widget.concealed;
}
