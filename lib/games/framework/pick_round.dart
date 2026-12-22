import 'package:flutter/widgets.dart';

import 'choice_run.dart';
import 'choice_training_screen.dart';
import 'play/play.dart';

/// A [PlayRound] for a game that asks for one of a few pieces. After an
/// answer the question turns into [right] or [wrong].
PlayRound pickRound(
  BuildContext context, {
  required PlayAsk ask,
  PlayAsk? right,
  required PlayAsk wrong,
  required String said,
  required PlayPick board,
  Widget? extras,
}) {
  final RoundRun run = board.run;
  return PlayRound(
    ask: !run.reviewing
        ? ask
        : run.correct
        ? right ?? ask
        : wrong,
    asks: [ask, ?right, wrong],
    minBoard: board.least(context),
    said: run.reviewing ? said : null,
    board: board,
    extras: extras,
  );
}
