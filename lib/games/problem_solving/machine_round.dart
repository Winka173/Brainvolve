import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_run.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';

/// Null while [action] does nothing. Taps wait while the one before is saved.
typedef MachinePress = VoidCallback? Function(String action);

/// The round of a game whose board is a machine to set or a yard to move in:
/// a drawing, a line under it that explains or warns, one main button and
/// quieter ones. The verdict comes once, at the end.
PlayRound machineRound(
  BuildContext context, {
  required RoundRun run,
  required ValueChanged<String>? act,
  required String prompt,
  required String solved,
  required String failed,
  required Widget Function(ValueChanged<String> send, MachinePress press) board,
  required double minBoard,
  String? note,
  String? help,
  bool exhausted = false,

  /// The board is checked by hand with the first; undo and restart otherwise.
  (String label, String action)? check,
  (String label, String action)? undo,
  List<(String label, String action)> quiet = const [],
  double hold = 1500,
}) {
  final copy = AppLocalizations.of(context);
  final asks = [
    PlayAsk(prompt, note: note),
    PlayAsk(solved, note: note),
    PlayAsk(failed, note: note),
  ];
  final ask =
      asks[!run.reviewing
          ? 0
          : run.correct
          ? 1
          : 2];
  VoidCallback? button(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);
  final main = check ?? undo;
  final text = main == null ? null : Text(main.$1, textAlign: TextAlign.center);
  return PlayRound(
    ask: ask,
    asks: asks,
    said: run.reviewing ? saidVerdict(context, run.correct, ask.title) : null,
    minBoard: minBoard,
    hold: hold,
    action: main == null
        ? null
        : check != null
        ? FilledButton(onPressed: button(main.$2), child: text)
        : OutlinedButton(onPressed: button(main.$2), child: text),
    extras: quiet.isEmpty
        ? null
        : Wrap(
            alignment: WrapAlignment.spaceEvenly,
            children: [
              for (final (label, action) in quiet)
                TextButton(
                  onPressed: button(action),
                  child: Text(label, textAlign: TextAlign.center),
                ),
            ],
          ),
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => Column(
        children: [
          Expanded(
            child: board(
              queue,
              (action) => run.canApply(action) ? () => queue(action) : null,
            ),
          ),
          if (help != null)
            BoardNote(
              run.reviewing
                  ? null
                  : exhausted
                  ? copy.spatialGridLimit
                  : help,
            ),
        ],
      ),
    ),
  );
}

/// The four arrows, for boards that are also swiped or moved with the
/// keyboard. An arrow that does nothing lies flat.
class ArrowPad extends StatelessWidget {
  const ArrowPad({super.key, required this.press, required this.label});

  /// By direction: up, right, down, left.
  final VoidCallback? Function(int direction) press;
  final String Function(String direction) label;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    PadKey key(int direction, IconData icon, String name) =>
        PadKey(icon: icon, label: label(name), onTap: press(direction));
    return PlayPad(
      most: 420,
      rows: [
        [
          key(3, Icons.arrow_back_rounded, copy.directionRushLeft),
          key(0, Icons.arrow_upward_rounded, copy.directionRushUp),
          key(2, Icons.arrow_downward_rounded, copy.directionRushDown),
          key(1, Icons.arrow_forward_rounded, copy.directionRushRight),
        ],
      ],
    );
  }
}
