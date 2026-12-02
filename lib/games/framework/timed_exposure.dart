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
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(widget.duration, () {
        setState(() => _visible = false);
        _sendHide();
      });
    });
  }

  @override
  void didUpdateWidget(covariant TimedExposure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_visible && !_sent && widget.hide != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sendHide());
    }
  }

  void _sendHide() {
    final hide = widget.hide;
    if (!mounted || _sent || hide == null) return;
    _sent = true;
    hide();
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
