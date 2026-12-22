import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'make_target_rules.dart';
import 'make_target_session.dart';
import 'quick_choice.dart';

class MakeTargetScreen extends StatelessWidget {
  const MakeTargetScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MakeTargetStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MakeTargetRun,
      MakeTargetSession,
      MakeTargetConflict
    >(
      initialSeed: initialSeed,
      title: copy.makeTargetTitle,
      introduction: copy.makeTargetIntro,
      resultTitle: copy.makeTargetResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MakeTargetTier.values[index];
        return copy.makeTargetScope(tier.rounds, tier.target);
      },
      practice: () => QuickChoiceRun(MakeTargetDeck.practice().questions),
      playRound: _play,
      actions: (
        active: store.activeMakeTarget,
        latest: store.latestMakeTarget,
        start: (seed, tier) => store.startMakeTarget(
          seed: seed,
          tier: MakeTargetTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMakeTarget(session, action, activeMs: elapsed),
        saveTime: store.saveMakeTargetTime,
        discard: store.discardMakeTarget,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  QuickChoiceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final q = run.puzzle;
  final numbers = q.data.skip(1).take(4).toList();
  final review = run.reviewing;
  String option(int i) =>
      review ? '${q.options[i]} = ${q.data[5 + i]}' : q.options[i];
  final ask = PlayAsk(copy.makeTargetPrompt(q.data[0]));
  return PlayRound(
    ask: ask,
    asks: [ask],
    said: review
        ? '${run.correct ? copy.quickChoiceRight : copy.quickChoiceWrong} '
              '${option(q.answerIndex)}'
        : null,
    minBoard: 110 + PlayGrid.least(q.options.length, columns: 1),
    hold: 1300,
    board: SampleBoard(
      height: 120,
      aspect: 2.6,
      share: .24,
      sample: CueFormula(
        numbers.join('   '),
        label: copy.makeTargetNumbers(numbers.join(', ')),
        size: 52,
      ),
      board: PlayGrid(
        count: q.options.length,
        columns: PlayFrame.sideways(context) ? 2 : 1,
        maxWidth: 420,
        minAspect: .12,
        maxAspect: .4,
        builder: (context, i) => PlayPiece(
          order: i,
          look: gradedLook(
            i,
            answer: q.answerIndex,
            chosen: run.selected,
            graded: review,
          ),
          face: PlayTheme.of(context).face(run.round),
          settles: i == run.selected,
          label: option(i),
          onTap: act == null || review ? null : () => act(i.toRadixString(20)),
          content: (look, ink) => PieceText(
            option(i),
            color: ink,
            size: 30,
            pad: const EdgeInsets.symmetric(horizontal: 30, vertical: 4),
            direction: TextDirection.ltr,
          ),
        ),
      ),
    ),
  );
}
