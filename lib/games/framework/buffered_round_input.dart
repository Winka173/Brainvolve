import 'dart:collection';

import 'package:flutter/widgets.dart';

import 'choice_run.dart';

/// Keeps round actions in order while the preceding action is saved.
class BufferedRoundInput extends StatefulWidget {
  const BufferedRoundInput({
    super.key,
    required this.run,
    required this.send,
    required this.builder,
  });

  final RoundRun run;
  final ValueChanged<String>? send;
  final Widget Function(BuildContext, ValueChanged<String>) builder;

  @override
  State<BufferedRoundInput> createState() => _BufferedRoundInputState();
}

class _BufferedRoundInputState extends State<BufferedRoundInput> {
  final _pending = Queue<String>();
  var _scheduled = false;
  var _waiting = false;

  @override
  void didUpdateWidget(covariant BufferedRoundInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.send != null) _waiting = false;
    _schedule();
  }

  void _queue(String action) {
    if (_pending.length >= 32) return;
    _pending.add(action);
    _schedule();
  }

  void _schedule() {
    if (_pending.isEmpty || _scheduled || _waiting || widget.send == null) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scheduled = false;
      final send = widget.send;
      if (send == null) return;
      while (_pending.isNotEmpty) {
        final action = _pending.removeFirst();
        if (!widget.run.canApply(action)) continue;
        _waiting = true;
        send(action);
        return;
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _queue);
}
