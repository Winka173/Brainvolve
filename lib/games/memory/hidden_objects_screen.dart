import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
import 'hidden_objects_rules.dart';
import 'hidden_objects_session.dart';
import 'object_recall_art.dart';
import 'object_recall_rules.dart';

class HiddenObjectsScreen extends StatelessWidget {
  const HiddenObjectsScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final HiddenObjectsStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      HiddenObjectsRun,
      HiddenObjectsSession,
      HiddenObjectsConflict
    >(
      initialSeed: initialSeed,
      title: copy.hiddenObjectsTitle,
      introduction: copy.hiddenObjectsIntro,
      resultTitle: copy.hiddenObjectsResult,
      resultSummary: (copy, run) =>
          copy.hiddenObjectsGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = HiddenObjectsTier.values[index];
        return copy.hiddenObjectsScope(tier.rounds, tier.side, tier.objects);
      },
      practice: () => HiddenObjectsRun(HiddenObjectsDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeHiddenObjects,
        latest: store.latestHiddenObjects,
        start: (seed, tier) => store.startHiddenObjects(
          seed: seed,
          tier: HiddenObjectsTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveHiddenObjects(session, action, activeMs: elapsed),
        saveTime: store.saveHiddenObjectsTime,
        discard: store.discardHiddenObjects,
      ),
    );
  }
}

String _describe(AppLocalizations copy, RecallObject item) =>
    copy.objectRecallDescription(
      copy.objectRecallFamily(item.family.name),
      copy.objectRecallMark(item.mark.name),
    );

String _coordinate(AppLocalizations copy, int side, int cell) =>
    copy.memoryPathCoordinate(cell ~/ side + 1, cell % side + 1);

PlayRound _play(
  BuildContext context,
  HiddenObjectsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final count = puzzle.query.length;
  final studying = run.phase == HiddenObjectsPhase.study;
  final recalling = run.phase == HiddenObjectsPhase.recall;
  final original = {
    for (final placement in puzzle.study) placement.cell: placement.object,
  };
  final chosen = {
    for (final (index, cell) in run.selected.indexed)
      cell: puzzle.query[index].object,
  };
  final asked = {
    for (final (index, placed) in puzzle.query.indexed) placed.cell: index,
  };
  RecallObject? at(int cell) => studying
      ? original[cell]
      : recalling
      ? chosen[cell]
      : run.reviewing
      ? original[cell] ?? chosen[cell]
      : null;
  bool hit(int cell) =>
      asked.containsKey(cell) && run.selected[asked[cell]!] == cell;
  final study = PlayAsk(
    copy.hiddenObjectsStudy,
    note: copy.hiddenObjectsStudyHint,
  );
  PlayAsk locate(bool all, int done) => PlayAsk(
    all ? copy.hiddenObjectsAllLocated : copy.hiddenObjectsLocate,
    note: copy.hiddenObjectsProgress(done, count),
  );
  final grade = run.reviewing
      ? copy.hiddenObjectsGrade(run.roundHits, count)
      : '';
  final asks = [study, locate(true, count), locate(false, count)];
  final sampled = recalling && !run.answeredAll;
  final board = SampleBoard(
    height: 80,
    aspect: 1.35,
    label: sampled ? _describe(copy, run.current.object) : null,
    sample: sampled
        ? ArtOnPiece(
            PlayTone.onFace,
            pad: 0,
            child: RecallObjectArt(run.current.object),
          )
        : null,
    board: RecallGrid(
      run: run,
      send: act,
      count: puzzle.side * puzzle.side,
      columns: puzzle.side,
      look: (cell) => run.reviewing
          ? hit(cell)
                ? PieceLook.right
                : asked.containsKey(cell)
                ? PieceLook.answer
                : chosen.containsKey(cell)
                ? PieceLook.wrong
                : PieceLook.rest
          : at(cell) == null
          ? PieceLook.idle
          : PieceLook.lit,
      content: (cell, look, ink) => switch (at(cell)) {
        final object? => ArtOnPiece(ink, child: RecallObjectArt(object)),
        null => null,
      },
      label: (cell) {
        final place = _coordinate(copy, puzzle.side, cell);
        final object = at(cell);
        final query = asked[cell];
        return run.reviewing && query != null
            ? hit(cell)
                  ? copy.hiddenObjectsRight(_describe(copy, object!))
                  : copy.hiddenObjectsWrong(
                      _describe(copy, object!),
                      _coordinate(copy, puzzle.side, run.selected[query]),
                    )
            : object == null
            ? place
            : copy.hiddenObjectsAt(_describe(copy, object), place);
      },
      action: recalling && !run.answeredAll
          ? (cell) => chosen.containsKey(cell) ? null : cell.toRadixString(36)
          : null,
    ),
  );
  final least = SampleBoard.least(puzzle.side * 50.0 + 24, height: 80);
  final extras = Visibility.maintain(
    visible: recalling,
    child: TextButton(
      onPressed: act != null && recalling && run.count > 0
          ? () => act(HiddenObjectsRun.undoAction)
          : null,
      child: Text(copy.hiddenObjectsUndo),
    ),
  );
  if (run.phase == HiddenObjectsPhase.delay) {
    return hiddenRound(
      context,
      duration: run.deck.delay,
      heading: copy.hiddenObjectsHidden,
      waiting: copy.hiddenObjectsWaiting,
      ready: copy.hiddenObjectsReady,
      label: copy.hiddenObjectsFind,
      reveal: act == null ? null : () => act(HiddenObjectsRun.revealAction),
      board: board,
      asks: asks,
      minBoard: least,
      extras: extras,
    );
  }
  return PlayRound(
    ask: studying
        ? study
        : recalling
        ? locate(run.answeredAll, run.count)
        : PlayAsk(grade, note: copy.hiddenObjectsCorrectLocations),
    asks: [
      ...asks,
      PlayAsk(copy.hiddenObjectsHidden, note: copy.hiddenObjectsWaiting),
    ],
    board: board,
    minBoard: least,
    said: run.reviewing ? saidVerdict(context, run.correct, grade) : null,
    action: studying
        ? FilledButton(
            onPressed: act == null
                ? null
                : () => act(HiddenObjectsRun.hideAction),
            child: Text(copy.hiddenObjectsHide),
          )
        : FilledButton(
            onPressed: act != null && run.answeredAll
                ? () => act(HiddenObjectsRun.gradeAction)
                : null,
            child: Text(copy.hiddenObjectsCheck),
          ),
    extras: extras,
  );
}
