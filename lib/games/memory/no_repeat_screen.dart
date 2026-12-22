import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'no_repeat_rules.dart';
import 'no_repeat_session.dart';

const _treasures = [
  Icons.diamond_rounded,
  Icons.star_rounded,
  Icons.favorite_rounded,
  Icons.anchor_rounded,
  Icons.cake_rounded,
  Icons.key_rounded,
  Icons.music_note_rounded,
  Icons.local_florist_rounded,
];

class NoRepeatScreen extends StatelessWidget {
  const NoRepeatScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NoRepeatStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<NoRepeatRun, NoRepeatSession, NoRepeatConflict>(
      initialSeed: initialSeed,
      title: copy.noRepeatTitle,
      introduction: copy.noRepeatIntro,
      resultTitle: copy.noRepeatResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalRight, run.roundCount),
      tierDescription: (index) =>
          copy.noRepeatScope(NoRepeatTier.values[index].items),
      practice: () => NoRepeatRun(NoRepeatDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeNoRepeat,
        latest: store.latestNoRepeat,
        start: (seed, tier) =>
            store.startNoRepeat(seed: seed, tier: NoRepeatTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveNoRepeat(session, action, activeMs: elapsed),
        saveTime: store.saveNoRepeatTime,
        discard: store.discardNoRepeat,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  NoRepeatRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final names = copy.noRepeatTreasures.split('|');
  final layout = run.layout;
  final prompt = PlayAsk(copy.noRepeatPrompt(run.round + 1, run.roundCount));
  final verdict = run.correct ? copy.noRepeatRight : copy.noRepeatWrong;
  return PlayRound(
    ask: run.reviewing ? PlayAsk(verdict) : prompt,
    asks: [prompt, PlayAsk(copy.noRepeatRight), PlayAsk(copy.noRepeatWrong)],
    said: run.reviewing ? verdict : null,
    hold: 600,
    minBoard: PlayGrid.least(layout.length),
    board: RecallGrid(
      run: run,
      send: act,
      count: layout.length,
      maxAspect: 1,
      settles: run.pickedSlot,
      faceOf: (slot) => _faces[layout[slot]],
      look: (slot) => !run.reviewing
          ? PieceLook.idle
          : slot == run.pickedSlot
          ? placeLook(run.correct)
          : PieceLook.rest,
      content: (slot, look, ink) => Padding(
        padding: const EdgeInsets.all(10),
        child: FittedBox(
          child: Icon(_treasures[layout[slot]], color: ink, size: 30),
        ),
      ),
      label: (slot) => names[layout[slot]],
      action: (slot) => run.reviewing ? null : '$slot',
    ),
  );
}

/// Every treasure keeps its own colour, wherever it lies.
const _faces = [
  Color(0xff63bdf0),
  Color(0xffffc93c),
  Color(0xfff58a7c),
  Color(0xff9aa5f7),
  Color(0xfff793c4),
  Color(0xffa9d957),
  Color(0xffb79cf2),
  Color(0xff5ccfc0),
];
