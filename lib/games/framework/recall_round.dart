import 'package:flutter/material.dart';

import 'choice_training_screen.dart';
import 'play/play.dart';

/// The step between looking and answering: the board lies face down for
/// [duration], then [label] may be pressed. The rest of the round's texts go
/// into [asks], so nothing moves from step to step.
PlayRound hiddenRound(
  BuildContext context, {
  required Duration duration,
  required String heading,
  required String waiting,
  required String ready,
  required String label,
  required VoidCallback? reveal,
  required Widget board,
  List<PlayAsk> asks = const [],
  double minBoard = 200,

  /// Quieter buttons of the next step, whose room is kept.
  Widget? extras,
}) {
  PlayRound step(String note, VoidCallback? press, {String? said}) => PlayRound(
    ask: PlayAsk(heading, note: note),
    asks: [
      ...asks,
      PlayAsk(heading, note: waiting),
      PlayAsk(heading, note: ready),
    ],
    said: said,
    board: board,
    minBoard: minBoard,
    action: FilledButton(onPressed: press, child: Text(label)),
    extras: extras,
  );
  final after = step(ready, reveal, said: ready);
  final before = step(waiting, null);
  return PlayRound(
    ask: before.ask,
    asks: before.asks,
    board: before.board,
    minBoard: before.minBoard,
    action: before.action,
    extras: before.extras,
    wait: (duration, after),
  );
}
