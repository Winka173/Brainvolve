import 'dart:async';

import 'package:flutter/widgets.dart';

/// Shows [shown] for [showMs], then [hidden] (until [reveal] is true, when
/// [shown] comes back). The one-off timer is cancelled on dispose; give the
/// widget a new key for every round.
class FlashThenHide extends StatefulWidget {
  const FlashThenHide({
    super.key,
    required this.showMs,
    required this.shown,
    required this.hidden,
    this.reveal = false,
  });

  final int showMs;
  final Widget shown;
  final Widget hidden;
  final bool reveal;

  @override
  State<FlashThenHide> createState() => _FlashThenHideState();
}

class _FlashThenHideState extends State<FlashThenHide> {
  Timer? _timer;
  var _hidden = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(Duration(milliseconds: widget.showMs), () {
      if (mounted) setState(() => _hidden = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 180),
    child: KeyedSubtree(
      key: ValueKey(_hidden && !widget.reveal),
      child: _hidden && !widget.reveal ? widget.hidden : widget.shown,
    ),
  );
}
