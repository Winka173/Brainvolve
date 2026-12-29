import 'package:flutter/widgets.dart';

import 'choice_run.dart';
import 'choice_training_screen.dart';
import 'play/play.dart';

/// A [PlayRound] for a game that asks for one of a few pieces. After an
/// answer the question turns into [right] or [wrong]. A [view] stands in for
/// the board where the game keeps a state of its own round it.
PlayRound pickRound(
  BuildContext context, {
  required PlayAsk ask,
  List<PlayAsk> asks = const [],
  PlayAsk? right,
  required PlayAsk wrong,
  required String said,
  required PlayPick board,
  Widget? view,
  Widget? extras,
}) {
  final RoundRun run = board.run;
  return PlayRound(
    ask: !run.reviewing
        ? ask
        : run.correct
        ? right ?? ask
        : wrong,
    asks: [ask, ...asks, ?right, wrong],
    minBoard: board.least(context),
    said: run.reviewing ? said : null,
    board: view ?? board,
    extras: extras,
  );
}
