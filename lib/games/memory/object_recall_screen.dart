import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
import 'object_recall_art.dart';
import 'object_recall_rules.dart';
import 'object_recall_session.dart';

class ObjectRecallScreen extends StatelessWidget {
  const ObjectRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ObjectRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ObjectRecallRun,
      ObjectRecallSession,
      ObjectRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.objectRecallTitle,
      introduction: copy.objectRecallIntro,
      resultTitle: copy.objectRecallResult,
      resultSummary: (copy, run) =>
          copy.objectRecallHits(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = ObjectRecallTier.values[index];
        return copy.objectRecallScope(
          tier.rounds,
          tier.targets,
          tier.delaySeconds,
        );
      },
      practice: () => ObjectRecallRun(ObjectRecallDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeObjectRecall,
        latest: store.latestObjectRecall,
        start: (seed, tier) => store.startObjectRecall(
          seed: seed,
          tier: ObjectRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveObjectRecall(session, action, activeMs: elapsed),
        saveTime: store.saveObjectRecallTime,
        discard: store.discardObjectRecall,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ObjectRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final targets = run.puzzle.targets;
  final options = run.puzzle.options;
  final study = PlayAsk(
    copy.objectRecallStudy,
    note: copy.objectRecallObserveHint,
  );
  final hits = copy.objectRecallHits(run.roundHits, targets.length);
  final find = PlayAsk(
    copy.objectRecallRecognize,
    note: run.reviewing
        ? hits
        : copy.objectRecallSelection(run.selected.length, targets.length),
  );
  final asks = [
    study,
    PlayAsk(
      copy.objectRecallRecognize,
      note: copy.objectRecallSelection(targets.length, targets.length),
    ),
  ];
  final answering = run.phase == ObjectRecallPhase.recognition || run.reviewing;
  final shown = run.phase == ObjectRecallPhase.study;
  final objects = answering ? options : targets;
  String describe(RecallObject object) => copy.objectRecallDescription(
    copy.objectRecallFamily(object.family.name),
    copy.objectRecallMark(object.mark.name),
  );
  final board = RecallGrid(
    run: run,
    send: act,
    count: objects.length,
    toggles: true,
    look: (index) => shown
        ? PieceLook.lit
        : answering
        ? markLook(
            marked: run.selected.contains(index),
            target: run.puzzle.contains(options[index]),
            graded: run.reviewing,
          )
        : PieceLook.idle,
    content: (index, look, ink) => !shown && !answering
        ? null
        : ArtOnPiece(ink, child: RecallObjectArt(objects[index])),
    label: (index) => !shown && !answering
        ? null
        : run.reviewing
        ? copy.objectRecallReviewed(
            describe(objects[index]),
            run.puzzle.contains(objects[index]) ? 'seen' : 'new',
          )
        : describe(objects[index]),
    action: answering && !run.reviewing
        ? (index) => run.canApply(index.toRadixString(16))
              ? index.toRadixString(16)
              : null
        : null,
  );
  final least = PlayGrid.least(options.length);
  if (run.phase == ObjectRecallPhase.delay) {
    return hiddenRound(
      context,
      duration: run.deck.delay,
      heading: copy.objectRecallHidden,
      waiting: copy.objectRecallWait,
      ready: copy.objectRecallReady,
      label: copy.objectRecallReveal,
      reveal: act == null ? null : () => act(ObjectRecallRun.revealAction),
      board: board,
      asks: asks,
      minBoard: least,
    );
  }
  return PlayRound(
    ask: shown ? study : find,
    asks: [
      ...asks,
      PlayAsk(copy.objectRecallHidden, note: copy.objectRecallWait),
    ],
    board: board,
    minBoard: least,
    said: run.reviewing ? saidVerdict(context, run.correct, hits) : null,
    action: shown
        ? FilledButton(
            onPressed: act == null
                ? null
                : () => act(ObjectRecallRun.hideAction),
            child: Text(copy.objectRecallHide),
          )
        : FilledButton(
            onPressed: act != null && run.canApply(ObjectRecallRun.submitAction)
                ? () => act(ObjectRecallRun.submitAction)
                : null,
            child: Text(copy.objectRecallCheck),
          ),
  );
}
