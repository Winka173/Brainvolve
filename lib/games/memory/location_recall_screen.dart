import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
import 'location_recall_map.dart';
import 'location_recall_rules.dart';
import 'location_recall_session.dart';

class LocationRecallScreen extends StatelessWidget {
  const LocationRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final LocationRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LocationRecallRun,
      LocationRecallSession,
      LocationRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.locationRecallTitle,
      introduction: copy.locationRecallIntro,
      resultTitle: copy.locationRecallResult,
      resultSummary: (copy, run) =>
          copy.locationRecallGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = LocationRecallTier.values[index];
        return copy.locationRecallScope(
          tier.rounds,
          tier.anchors,
          tier.landmarks,
          tier.delaySeconds,
        );
      },
      practice: () => LocationRecallRun(LocationRecallDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeLocationRecall,
        latest: store.latestLocationRecall,
        start: (seed, tier) => store.startLocationRecall(
          seed: seed,
          tier: LocationRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveLocationRecall(session, action, activeMs: elapsed),
        saveTime: store.saveLocationRecallTime,
        discard: store.discardLocationRecall,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  LocationRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final map = run.map;
  final total = map.placements.length;
  final studying = run.phase == LocationRecallPhase.study;
  final locating = run.phase == LocationRecallPhase.locate;
  final original = {
    for (final item in map.placements) item.anchor: item.landmark,
  };
  final chosen = {
    for (final (index, anchor) in run.answers.indexed)
      anchor: map.placements[index].landmark,
  };
  final study = PlayAsk(
    copy.locationRecallStudy,
    note: copy.locationRecallStudyHelp,
  );
  PlayAsk find(String title, int done) =>
      PlayAsk(title, note: copy.locationRecallProgress(done, total));
  final asks = [
    study,
    find(copy.locationRecallLocate, total),
    for (final item in map.placements)
      find(
        copy.locationRecallFind(locationLandmarkName(copy, item.landmark)),
        total,
      ),
  ];
  final hits = run.reviewing
      ? copy.locationRecallGrade(run.roundHits, total)
      : '';
  final current = locating && !run.allPlaced ? run.current : null;
  final board = SampleBoard(
    height: 76,
    aspect: 1.2,
    share: .16,
    label: current == null ? null : locationLandmarkName(copy, current),
    sample: current == null
        ? null
        : FittedBox(
            child: Icon(locationLandmarkIcon(current), color: PlayTone.onFace),
          ),
    board: LocationRecallMap(
      map: map,
      markers: studying || run.reviewing
          ? original
          : locating
          ? chosen
          : const {},
      // Where a landmark was put that belongs somewhere else.
      chosen: run.reviewing ? chosen : null,
      names: studying || run.reviewing,
      onChoose: act == null || current == null
          ? null
          : (anchor) => act(LocationRecallRun.choose(anchor)),
    ),
  );
  final least = SampleBoard.least(330, height: 76);
  final extras = Visibility.maintain(
    visible: locating,
    child: TextButton(
      onPressed: act != null && locating && run.answers.isNotEmpty
          ? () => act(LocationRecallRun.undoAction)
          : null,
      child: Text(copy.locationRecallUndo),
    ),
  );
  if (run.phase == LocationRecallPhase.delay) {
    return hiddenRound(
      context,
      duration: run.deck.delay,
      heading: copy.locationRecallHidden,
      waiting: copy.locationRecallWait,
      ready: copy.locationRecallReady,
      label: copy.locationRecallStart,
      reveal: act == null ? null : () => act(LocationRecallRun.beginAction),
      board: board,
      asks: asks,
      minBoard: least,
      extras: extras,
    );
  }
  return PlayRound(
    ask: studying
        ? study
        : current != null
        ? find(
            copy.locationRecallFind(locationLandmarkName(copy, current)),
            run.answers.length,
          )
        : locating
        ? find(copy.locationRecallLocate, total)
        : PlayAsk(hits, note: copy.locationRecallOriginal),
    asks: [
      ...asks,
      PlayAsk(copy.locationRecallHidden, note: copy.locationRecallWait),
    ],
    board: board,
    minBoard: least,
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            [
              hits,
              for (final (index, item) in map.placements.indexed)
                if (run.answers[index] != item.anchor)
                  copy.locationRecallCorrection(
                    locationLandmarkName(copy, item.landmark),
                    locationAnchorName(copy, run.answers[index]),
                    locationAnchorName(copy, item.anchor),
                  ),
            ].join(' '),
          )
        : null,
    action: studying
        ? FilledButton(
            onPressed: act == null
                ? null
                : () => act(LocationRecallRun.hideAction),
            child: Text(copy.locationRecallHide),
          )
        : FilledButton(
            onPressed: act != null && locating && run.allPlaced
                ? () => act(LocationRecallRun.gradeAction)
                : null,
            child: Text(copy.locationRecallCheck),
          ),
    extras: extras,
  );
}
