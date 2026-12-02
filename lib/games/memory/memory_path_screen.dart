import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import 'memory_path_board.dart';
import 'memory_path_rules.dart';
import 'memory_path_session.dart';

class MemoryPathScreen extends StatelessWidget {
  const MemoryPathScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MemoryPathStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MemoryPathRun,
      MemoryPathSession,
      MemoryPathConflict
    >(
      initialSeed: initialSeed,
      title: copy.memoryPathTitle,
      introduction: copy.memoryPathIntro,
      resultTitle: copy.memoryPathResult,
      resultSummary: (copy, run) =>
          copy.memoryPathGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = MemoryPathTier.values[index];
        return copy.memoryPathScope(tier.rounds, tier.side, tier.length - 1);
      },
      practice: () => MemoryPathRun(MemoryPathDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeMemoryPath,
        latest: store.latestMemoryPath,
        start: (seed, tier) => store.startMemoryPath(
          seed: seed,
          tier: MemoryPathTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMemoryPath(session, action, activeMs: elapsed),
        saveTime: store.saveMemoryPathTime,
        discard: store.discardMemoryPath,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MemoryPathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final steps = puzzle.route.length - 1;
  final hide = act == null ? null : () => act(MemoryPathRun.hideAction);
  return switch (run.phase) {
    MemoryPathPhase.show => [
      TimedExposure(
        key: ValueKey(run.round),
        duration: run.deck.exposure,
        hide: hide,
        visible: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.memoryPathObserve),
            const SizedBox(height: 8),
            Text(copy.memoryPathObserveHint),
            const SizedBox(height: 14),
            MemoryPathBoard(puzzle: puzzle, route: puzzle.route),
          ],
        ),
        concealed: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.memoryPathHidden),
            const SizedBox(height: 12),
            FilledButton(onPressed: hide, child: Text(copy.memoryPathContinue)),
          ],
        ),
      ),
    ],
    MemoryPathPhase.recall => [
      ChoiceHeading(copy.memoryPathTrace),
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(copy.memoryPathProgress(run.route.length - 1, steps)),
      ),
      const SizedBox(height: 10),
      MemoryPathBoard(puzzle: puzzle, route: run.route, run: run, act: act),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: act != null && run.canApply(MemoryPathRun.gradeAction)
            ? () => act(MemoryPathRun.gradeAction)
            : null,
        child: Text(copy.memoryPathCheck),
      ),
      TextButton(
        onPressed: act != null && run.canApply(MemoryPathRun.undoAction)
            ? () => act(MemoryPathRun.undoAction)
            : null,
        child: Text(copy.memoryPathUndo),
      ),
    ],
    MemoryPathPhase.review => [
      ChoiceHeading(copy.memoryPathGrade(run.currentHits, steps)),
      const SizedBox(height: 12),
      Text(copy.memoryPathExpected),
      const SizedBox(height: 8),
      MemoryPathBoard(puzzle: puzzle, route: puzzle.route),
      const SizedBox(height: 12),
      Text(
        copy.memoryPathYourRoute(
          run.route
              .map(
                (cell) => copy.memoryPathCoordinate(
                  cell ~/ puzzle.side + 1,
                  cell % puzzle.side + 1,
                ),
              )
              .join(' / '),
        ),
      ),
    ],
  };
}
