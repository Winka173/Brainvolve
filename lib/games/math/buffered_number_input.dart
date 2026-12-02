import 'dart:collection';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../framework/choice_run.dart';

/// Keeps physical keystrokes in order while the preceding action is saved.
class BufferedNumberInput extends StatefulWidget {
  const BufferedNumberInput({
    super.key,
    required this.run,
    required this.send,
    required this.builder,
  });

  final RoundRun run;
  final ValueChanged<String>? send;
  final Widget Function(BuildContext, ValueChanged<String>) builder;

  @override
  State<BufferedNumberInput> createState() => _BufferedNumberInputState();
}

class _BufferedNumberInputState extends State<BufferedNumberInput> {
  final _pending = Queue<String>();
  var _scheduled = false;
  var _waiting = false;

  @override
  void didUpdateWidget(covariant BufferedNumberInput oldWidget) {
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

Map<ShortcutActivator, VoidCallback> digitBindings(
  ValueChanged<String> queue,
) => {
  for (var digit = 0; digit < 10; digit++) ...{
    SingleActivator(_digits[digit]): () => queue('$digit'),
    SingleActivator(_keypad[digit]): () => queue('$digit'),
  },
};

const _digits = [
  LogicalKeyboardKey.digit0,
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

const _keypad = [
  LogicalKeyboardKey.numpad0,
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];
