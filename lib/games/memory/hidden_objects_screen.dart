import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  HiddenObjectsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return switch (run.phase) {
    HiddenObjectsPhase.study => [
      ChoiceHeading(copy.hiddenObjectsStudy),
      const SizedBox(height: 8),
      Text(copy.hiddenObjectsStudyHint),
      const SizedBox(height: 12),
      _ObjectGrid(
        side: puzzle.side,
        objects: {
          for (final placement in puzzle.study)
            placement.cell: placement.object,
        },
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: act == null ? null : () => act(HiddenObjectsRun.hideAction),
        child: Text(copy.hiddenObjectsHide),
      ),
    ],
    HiddenObjectsPhase.delay => [
      HiddenStudyInterval(
        duration: run.deck.delay,
        heading: copy.hiddenObjectsHidden,
        waiting: copy.hiddenObjectsWaiting,
        ready: copy.hiddenObjectsReady,
        revealLabel: copy.hiddenObjectsFind,
        reveal: act == null ? null : () => act(HiddenObjectsRun.revealAction),
      ),
    ],
    HiddenObjectsPhase.recall => _recall(context, run, act),
    HiddenObjectsPhase.review => [
      ChoiceHeading(
        copy.hiddenObjectsGrade(run.roundHits, puzzle.query.length),
      ),
      const SizedBox(height: 12),
      Text(copy.hiddenObjectsCorrectLocations),
      const SizedBox(height: 6),
      _ObjectGrid(
        side: puzzle.side,
        objects: {
          for (final placement in puzzle.study)
            placement.cell: placement.object,
        },
      ),
      const SizedBox(height: 12),
      ...[
        for (final (index, placed) in puzzle.query.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              placed.cell == run.selected[index]
                  ? copy.hiddenObjectsRight(_describe(copy, placed.object))
                  : copy.hiddenObjectsWrong(
                      _describe(copy, placed.object),
                      _coordinate(copy, puzzle.side, run.selected[index]),
                    ),
            ),
          ),
      ],
    ],
  };
}

String _describe(AppLocalizations copy, RecallObject item) =>
    copy.objectRecallDescription(
      copy.objectRecallFamily(item.family.name),
      copy.objectRecallMark(item.mark.name),
    );

String _coordinate(AppLocalizations copy, int side, int cell) =>
    copy.memoryPathCoordinate(cell ~/ side + 1, cell % side + 1);

List<Widget> _recall(
  BuildContext context,
  HiddenObjectsRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final color = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  return [
    ChoiceHeading(
      run.answeredAll ? copy.hiddenObjectsAllLocated : copy.hiddenObjectsLocate,
    ),
    const SizedBox(height: 8),
    Text(copy.hiddenObjectsProgress(run.count, puzzle.query.length)),
    if (!run.answeredAll) ...[
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(
          color: color.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            ExcludeSemantics(child: RecallObjectArt(run.current.object)),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(_describe(copy, run.current.object)),
              ),
            ),
          ],
        ),
      ),
    ],
    const SizedBox(height: 12),
    _ObjectGrid(
      side: puzzle.side,
      objects: {
        for (final (index, cell) in run.selected.indexed)
          cell: puzzle.query[index].object,
      },
      assign: act == null || run.answeredAll
          ? null
          : (cell) => act(cell.toRadixString(36)),
    ),
    const SizedBox(height: 16),
    FilledButton(
      onPressed: act != null && run.answeredAll
          ? () => act(HiddenObjectsRun.gradeAction)
          : null,
      child: Text(copy.hiddenObjectsCheck),
    ),
    TextButton(
      onPressed: act != null && run.count > 0
          ? () => act(HiddenObjectsRun.undoAction)
          : null,
      child: Text(copy.hiddenObjectsUndo),
    ),
  ];
}

class _ObjectGrid extends StatelessWidget {
  const _ObjectGrid({required this.side, required this.objects, this.assign});

  final int side;
  final Map<int, RecallObject> objects;
  final ValueChanged<int>? assign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox.square(
        dimension: math.min(405.0, limits.maxWidth),
        child: GridView.count(
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: side,
          crossAxisSpacing: 5,
          mainAxisSpacing: 5,
          children: [
            for (var cell = 0; cell < side * side; cell++)
              _square(context, cell),
          ],
        ),
      ),
    ),
  );

  Widget _square(BuildContext context, int cell) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final placement = objects[cell];
    final position = _coordinate(copy, side, cell);
    final label = placement == null
        ? position
        : copy.hiddenObjectsAt(_describe(copy, placement), position);
    final onTap = assign != null && placement == null
        ? () => assign!(cell)
        : null;
    final fill = placement == null
        ? colors.surfaceContainerLow
        : colors.primaryContainer;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9),
      side: BorderSide(
        color: placement == null ? colors.outlineVariant : colors.primary,
      ),
    );
    final art = placement == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.all(3),
            child: Center(child: RecallObjectArt(placement)),
          );
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      button: assign != null,
      enabled: assign == null ? null : onTap != null,
      onTap: onTap,
      child: assign == null
          ? Material(shape: shape, color: fill, child: art)
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: fill,
                disabledBackgroundColor: fill,
                shape: shape,
                side: shape.side,
              ),
              child: art,
            ),
    );
  }
}
