import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/cue_recall_run.dart';
import 'reverse_sequence_rules.dart';
import 'reverse_sequence_session.dart';

class ReverseSequenceScreen extends StatelessWidget {
  const ReverseSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReverseSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ReverseSequenceRun,
      ReverseSequenceSession,
      ReverseSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.reverseSequenceTitle,
      introduction: copy.reverseSequenceIntro,
      resultTitle: copy.reverseSequenceResult,
      resultSummary: (copy, run) =>
          copy.reverseSequenceGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = ReverseSequenceTier.values[index];
        return copy.reverseSequenceScope(
          tier.rounds,
          tier.shortest,
          tier.longest,
        );
      },
      practice: () => ReverseSequenceRun(const ReverseSequenceDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeReverseSequence,
        latest: store.latestReverseSequence,
        start: (seed, tier) => store.startReverseSequence(
          seed: seed,
          tier: ReverseSequenceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveReverseSequence(session, action, activeMs: elapsed),
        saveTime: store.saveReverseSequenceTime,
        discard: store.discardReverseSequence,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ReverseSequenceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final cues = run.puzzle.cues;
  final total = cues.length;
  final showing = run.phase == CueRecallPhase.show;
  SequenceRow row(List<int> digits, {bool judged = false}) => SequenceRow(
    length: total,
    direction: TextDirection.ltr,
    next: !run.reviewing,
    items: [
      for (final (i, digit) in digits.indexed)
        (
          content: (ink) => PieceText('$digit', color: ink, size: 30),
          label: copy.reverseSequencePosition(i + 1, digit),
          face: null,
          look: judged
              ? placeLook(digit == run.expectedOrder[i])
              : PieceLook.idle,
        ),
    ],
  );
  PlayAsk watch(int index) => PlayAsk(
    copy.reverseSequenceWatch,
    note: copy.reverseSequenceCueProgress(index + 1, total),
  );
  PlayAsk enter(int count) => PlayAsk(
    copy.reverseSequenceEnter,
    note: copy.reverseSequenceHint,
    line: copy.reverseSequenceCount(count, total),
  );
  if (run.reviewing) {
    final grade = copy.reverseSequenceGrade(run.roundHits, total);
    return PlayRound(
      ask: PlayAsk(grade),
      said: saidVerdict(context, run.correct, grade),
      minBoard: SequenceStage.least,
      board: SequenceReview([
        (copy.reverseSequenceOriginal, row(cues)),
        (copy.reverseSequenceExpected, row(run.expectedOrder)),
        (copy.reverseSequenceEntered, row(run.answer, judged: true)),
      ]),
      extras: const SizedBox(height: 48),
    );
  }
  return PlayRound(
    ask: showing ? watch(run.cueIndex) : enter(run.answer.length),
    asks: [watch(0), enter(0)],
    minBoard: SequenceStage.least,
    board: SequenceStage(
      places: showing
          ? SequenceRow(
              length: total,
              direction: TextDirection.ltr,
              next: true,
              items: List.filled(run.cueIndex, null),
            )
          : row(run.answer),
      child: showing
          ? PlayExposure(
              id: (run.round, run.cueIndex),
              duration: Duration(milliseconds: run.deck.exposureMs),
              gap: Duration(milliseconds: run.deck.gapMs),
              hide: act == null ? null : () => act(CueRecallRun.nextCue),
              builder: (context, shown) => SequenceCue(
                shown: shown,
                label: copy.reverseSequenceDigit(run.currentCue),
                child: PieceText(
                  '${run.currentCue}',
                  color: PlayTone.onFace,
                  size: 130,
                ),
              ),
            )
          : SequencePad(
              run: run,
              send: act,
              count: run.puzzle.pad.length,
              enabled: run.answer.length < total,
              label: (index) => '${run.puzzle.pad[index]}',
              content: (index, ink) =>
                  PieceText('${run.puzzle.pad[index]}', color: ink, size: 44),
            ),
    ),
    action: Visibility.maintain(
      visible: !showing,
      child: FilledButton(
        onPressed: act != null && run.canApply(CueRecallRun.submitAction)
            ? () => act(CueRecallRun.submitAction)
            : null,
        child: Text(copy.reverseSequenceCheck),
      ),
    ),
    extras: Visibility.maintain(
      visible: !showing,
      child: TextButton(
        onPressed: act != null && run.canApply(CueRecallRun.undoAction)
            ? () => act(CueRecallRun.undoAction)
            : null,
        child: Text(copy.reverseSequenceUndo),
      ),
    ),
  );
}
