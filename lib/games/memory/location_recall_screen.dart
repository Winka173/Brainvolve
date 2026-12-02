import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  LocationRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final map = run.map;
  switch (run.phase) {
    case LocationRecallPhase.study:
      return [
        ChoiceHeading(copy.locationRecallStudy),
        const SizedBox(height: 8),
        Text(copy.locationRecallStudyHelp),
        const SizedBox(height: 12),
        LocationRecallMap(
          map: map,
          markers: {
            for (final item in map.placements) item.anchor: item.landmark,
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            for (final landmark in map.placements.map((item) => item.landmark))
              _LandmarkLabel(landmark),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: act == null
              ? null
              : () => act(LocationRecallRun.hideAction),
          child: Text(copy.locationRecallHide),
        ),
      ];
    case LocationRecallPhase.delay:
      return [
        HiddenStudyInterval(
          duration: run.deck.delay,
          heading: copy.locationRecallHidden,
          waiting: copy.locationRecallWait,
          ready: copy.locationRecallReady,
          revealLabel: copy.locationRecallStart,
          reveal: act == null ? null : () => act(LocationRecallRun.beginAction),
        ),
      ];
    case LocationRecallPhase.locate:
      return [
        ChoiceHeading(copy.locationRecallLocate),
        const SizedBox(height: 8),
        Text(
          copy.locationRecallProgress(
            run.answers.length,
            map.placements.length,
          ),
        ),
        if (!run.allPlaced) ...[
          const SizedBox(height: 10),
          _LandmarkLabel(run.current, highlighted: true),
        ],
        const SizedBox(height: 12),
        LocationRecallMap(
          map: map,
          markers: {
            for (final (index, anchor) in run.answers.indexed)
              anchor: map.placements[index].landmark,
          },
          onChoose: act == null || run.allPlaced
              ? null
              : (anchor) => act(LocationRecallRun.choose(anchor)),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: act != null && run.allPlaced
              ? () => act(LocationRecallRun.gradeAction)
              : null,
          child: Text(copy.locationRecallCheck),
        ),
        TextButton(
          onPressed: act != null && run.answers.isNotEmpty
              ? () => act(LocationRecallRun.undoAction)
              : null,
          child: Text(copy.locationRecallUndo),
        ),
      ];
    case LocationRecallPhase.review:
      return [
        ChoiceHeading(
          copy.locationRecallGrade(run.roundHits, map.placements.length),
        ),
        const SizedBox(height: 10),
        Text(copy.locationRecallOriginal),
        const SizedBox(height: 10),
        LocationRecallMap(
          map: map,
          markers: {
            for (final item in map.placements) item.anchor: item.landmark,
          },
        ),
        const SizedBox(height: 14),
        for (final (index, item) in map.placements.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              run.answers[index] == item.anchor
                  ? copy.locationRecallAt(
                      locationLandmarkName(copy, item.landmark),
                      locationAnchorName(copy, item.anchor),
                    )
                  : copy.locationRecallCorrection(
                      locationLandmarkName(copy, item.landmark),
                      locationAnchorName(copy, run.answers[index]),
                      locationAnchorName(copy, item.anchor),
                    ),
            ),
          ),
      ];
  }
}

class _LandmarkLabel extends StatelessWidget {
  const _LandmarkLabel(this.landmark, {this.highlighted = false});

  final MapLandmark landmark;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final name = locationLandmarkName(copy, landmark);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: highlighted
            ? colors.primaryContainer
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: highlighted ? MainAxisSize.max : MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(locationLandmarkIcon(landmark), size: 22),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Semantics(
                liveRegion: highlighted,
                child: Text(highlighted ? copy.locationRecallFind(name) : name),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
