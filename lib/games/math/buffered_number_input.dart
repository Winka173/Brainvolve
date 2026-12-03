import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export '../framework/buffered_round_input.dart' show BufferedRoundInput;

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
