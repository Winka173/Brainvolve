import 'package:flutter/widgets.dart';

/// A window of time that starts with its first frame. [builder] hears when it
/// has closed, and [onEnd] is called once, as soon as it is not null.
class PacedWindow extends StatefulWidget {
  const PacedWindow({
    required super.key,
    required this.total,
    required this.left,
    required this.onEnd,
    required this.builder,
  });

  /// In milliseconds.
  final int total, left;
  final VoidCallback? onEnd;
  final Widget Function(BuildContext context, bool open) builder;

  @override
  State<PacedWindow> createState() => _PacedWindowState();
}

class _PacedWindowState extends State<PacedWindow>
    with SingleTickerProviderStateMixin {
  late final _meter = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.total),
    value: 1 - widget.left / widget.total,
    animationBehavior: AnimationBehavior.preserve,
  );
  var _sent = false;

  @override
  void initState() {
    super.initState();
    _meter.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {});
        _endAfterFrame();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _meter.isCompleted ? _endAfterFrame() : _meter.forward();
    });
  }

  @override
  void didUpdateWidget(PacedWindow old) {
    super.didUpdateWidget(old);
    if (_meter.isCompleted && widget.onEnd != null) _endAfterFrame();
  }

  void _endAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _sent) return;
    final end = widget.onEnd;
    if (end == null) return;
    _sent = true;
    end();
  });

  @override
  void dispose() {
    _meter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, !_meter.isCompleted);
}
