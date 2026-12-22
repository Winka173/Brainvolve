import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../buffered_round_input.dart';
import '../choice_run.dart';
import 'play_frame.dart';
import 'play_grid.dart';
import 'play_pad.dart';
import 'play_piece.dart';
import 'play_stream.dart';
import 'play_text.dart';
import 'play_tone.dart';

/// A place that shows what is being typed.
@immutable
class TypeSlot {
  const TypeSlot({
    required this.text,
    required this.label,
    this.name,
    this.active = true,
    this.onTap,
    this.right,
    this.answer,
  });

  /// What was typed so far.
  final String text;

  /// For screen readers, the typed text included.
  final String label;

  /// Written over the slot where there are several.
  final String? name;

  /// Typing goes here.
  final bool active;

  /// Chooses this slot.
  final VoidCallback? onTap;

  /// The verdict, once there is one, and what should have been typed.
  final bool? right;
  final String? answer;
}

/// The one key a game adds to the digits: a sign, a comma or a slash.
typedef TypeExtra = ({
  String action,
  String text,
  String label,
  Set<LogicalKeyboardKey> keys,
});

/// Typing a number: the question on a card, what was typed under it and a
/// keypad that is always there, so no system keyboard covers anything. The
/// keyboard of a computer types as well.
class NumberStage extends StatelessWidget {
  const NumberStage({
    super.key,
    required this.run,
    required this.send,
    required this.slots,
    required this.erase,
    required this.eraseLabel,
    required this.check,
    required this.can,
    this.type,
    this.cue,
    this.aspect = 2.1,
    this.mostCue = 190,
    this.face,
    this.extra,
    this.keys = const {},
    this.review,
  });

  final RoundRun run;
  final ValueChanged<String>? send;

  /// Drawn in [PlayTone.onFace] on the card.
  final Widget? cue;
  final double aspect, mostCue;
  final List<TypeSlot> slots;

  /// Actions of the game; a digit's is the digit itself.
  final String erase, check;
  final String eraseLabel;
  final TypeExtra? extra;

  /// More keys of a computer keyboard.
  final Map<LogicalKeyboardKey, String> keys;

  /// Whether an action counts now; the run's rules.
  final bool Function(String action) can;

  /// Hears the keys instead of [send], where the game keeps what is typed to
  /// itself until the whole answer is given.
  final ValueChanged<String>? type;
  final Color? face;

  /// Takes the keypad's place once there is something to read.
  final Widget? review;

  /// The least height with or without a card.
  static double least({bool cue = true, bool names = false}) =>
      (cue ? 346 : 280) + (names ? 22 : 0);

  static final _digit = RegExp(r'^(Numpad )?[0-9]$');

  /// The digit on a key of either block, or null.
  static String? digitOf(LogicalKeyboardKey key) =>
      _digit.hasMatch(key.keyLabel)
      ? key.keyLabel.substring(key.keyLabel.length - 1)
      : null;

  String? _action(LogicalKeyboardKey key) => switch (key) {
    LogicalKeyboardKey.backspace => erase,
    LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter => check,
    _ =>
      extra != null && extra!.keys.contains(key)
          ? extra!.action
          : keys[key] ?? digitOf(key),
  };

  @override
  Widget build(BuildContext context) => BufferedRoundInput(
    run: run,
    send: send,
    builder: (context, queue) => Focus(
      key: ValueKey(run.round),
      autofocus: true,
      includeSemantics: false,
      onKeyEvent: (node, event) {
        if (event is KeyUpEvent || review != null) {
          return KeyEventResult.ignored;
        }
        final action = _action(event.logicalKey);
        if (action == null ||
            // A key reached with Tab keeps its own Enter.
            action == check &&
                (event is! KeyDownEvent || !node.hasPrimaryFocus)) {
          return KeyEventResult.ignored;
        }
        (type ?? queue)(action);
        return KeyEventResult.handled;
      },
      child: LayoutBuilder(
        builder: (context, box) => _lay(context, box.biggest, type ?? queue),
      ),
    ),
  );

  Widget _lay(BuildContext context, Size size, ValueChanged<String> queue) {
    final names = slots.any((slot) => slot.name != null);
    final low = size.height < 420 && !PlayFrame.sideways(context);
    final line = (low ? 56.0 : 64.0) + (names ? 22 : 0);
    final gap = low ? 8.0 : 12.0;
    final answers = SizedBox(
      height: line,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Row(
            spacing: 10,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final slot in slots) ...[
                Flexible(child: _Slot(slot, slots.length)),
                if (slot.right == false && slot.answer != null)
                  Flexible(
                    child: _Slot(
                      TypeSlot(
                        text: slot.answer!,
                        label: slot.answer!,
                        name: names ? '' : null,
                        right: true,
                      ),
                      slots.length,
                      pointed: true,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
    final card = switch (cue) {
      final cue? => CuePiece(aspect: aspect, most: mostCue, child: cue),
      null => null,
    };
    if (PlayFrame.sideways(context)) {
      return Row(
        spacing: 14,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                if (card != null) Expanded(child: card),
                answers,
              ],
            ),
          ),
          Expanded(flex: 5, child: review ?? _pad(context, queue)),
        ],
      );
    }
    // Keys of 48, and no taller than they are useful.
    final rest = size.height - line - gap * (card == null ? 1 : 2);
    final pad = (card == null ? rest : rest * .62)
        .clamp(math.min(216.0, rest), card == null ? 330.0 : 304.0)
        .toDouble();
    return Column(
      children: [
        if (card != null) ...[
          Expanded(child: card),
          SizedBox(height: gap),
        ] else
          const Spacer(),
        answers,
        SizedBox(height: gap),
        SizedBox(height: pad, child: review ?? _pad(context, queue)),
        if (card == null) const Spacer(),
      ],
    );
  }

  Widget _pad(BuildContext context, ValueChanged<String> queue) {
    PadKey key(
      String action, {
      String? text,
      IconData? icon,
      String? label,
      int flex = 1,
    }) => PadKey(
      text: text,
      icon: icon,
      label: label,
      flex: flex,
      face: icon != null || action.length > 1 ? PlayTone.plain : null,
      onTap: can(action) ? () => queue(action) : null,
    );
    final digits = [for (var d = 1; d < 10; d++) key('$d', text: '$d')];
    return PlayPad(
      most: 380,
      face: face,
      rows: [
        digits.sublist(0, 3),
        digits.sublist(3, 6),
        digits.sublist(6),
        [
          if (extra case final more?)
            key(more.action, text: more.text, label: more.label),
          key('0', text: '0', flex: extra == null ? 2 : 1),
          key(erase, icon: Icons.backspace_rounded, label: eraseLabel),
        ],
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot(this.slot, this.count, {this.pointed = false});

  final TypeSlot slot;
  final int count;

  /// The right answer beside a wrong one.
  final bool pointed;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final right = slot.right;
    final Widget box;
    if (right != null) {
      box = PlayPiece(
        quick: true,
        face: PlayTone.plain,
        look: pointed
            ? PieceLook.answer
            : right
            ? PieceLook.right
            : PieceLook.wrong,
        settles: !pointed,
        content: (look, ink) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 10),
            VerdictMark(right, 1, ink, 24),
            Expanded(
              child: PieceText(
                slot.text,
                color: ink,
                direction: TextDirection.ltr,
              ),
            ),
          ],
        ),
      );
    } else {
      final well = CustomPaint(
        foregroundPainter: slot.active ? _Ring(tone.ink) : null,
        child: PlayWell(
          radius: 16,
          child: slot.text.isEmpty
              ? (slot.active ? Center(child: _Caret(tone.ink)) : null)
              : PieceText(
                  slot.text,
                  color: tone.ink,
                  size: 36,
                  direction: TextDirection.ltr,
                ),
        ),
      );
      box = slot.onTap == null
          ? well
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: slot.onTap,
                child: well,
              ),
            );
    }
    return Semantics(
      container: true,
      label: slot.label,
      liveRegion: slot.active,
      selected: slot.onTap == null ? null : slot.active,
      button: slot.onTap == null ? null : true,
      onTap: slot.onTap,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: count == 1 ? 230 : 210),
        child: Column(
          children: [
            if (slot.name case final name?)
              SizedBox(
                height: 24,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, style: playText(context, 15)),
                  ),
                ),
              ),
            Expanded(
              child: SizedBox(width: double.infinity, child: box),
            ),
          ],
        ),
      ),
    );
  }
}

class _Caret extends StatelessWidget {
  const _Caret(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: .7),
      borderRadius: BorderRadius.circular(2),
    ),
    child: const SizedBox(width: 3, height: 30),
  );
}

class _Ring extends CustomPainter {
  const _Ring(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1.5),
      const Radius.circular(15),
    ),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_Ring old) => old.color != color;
}

/// A calculation on a card, read from the left in every language.
class CueFormula extends StatelessWidget {
  const CueFormula(this.text, {super.key, this.label, this.size = 64});

  final String text;

  /// The words for screen readers.
  final String? label;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    excludeSemantics: label != null,
    child: PieceText(
      text.replaceAll(' ', '\u00a0'),
      color: PlayTone.onFace,
      size: size,
      direction: TextDirection.ltr,
    ),
  );
}

/// Facts on a card, one to a line, as large as fit.
class CueLines extends StatelessWidget {
  const CueLines(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final line in lines)
        Expanded(
          child: Semantics(
            container: true,
            child: PieceText(line, color: PlayTone.onFace, size: 22),
          ),
        ),
    ],
  );
}
