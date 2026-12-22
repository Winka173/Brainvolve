import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'link_board.dart';
import 'machine_round.dart';
import 'number_link_rules.dart';
import 'number_link_session.dart';

class NumberLinkScreen extends StatelessWidget {
  const NumberLinkScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final NumberLinkStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberLinkRun,
      NumberLinkSession,
      NumberLinkConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: NumberLinkDeck.gameId,
      levelDifficulty: (seed, tier) =>
          NumberLinkDeck(seed: seed, tier: NumberLinkTier.values[tier]).puzzles
              .fold<int>(
                0,
                (sum, p) =>
                    sum + p.solution.fold<int>(0, (s, path) => s + path.length),
              )
              .toDouble(),
      ruleLine: (copy) => copy.ruleNumberLink,
      title: copy.numberLinkTitle,
      introduction: copy.numberLinkIntro,
      resultTitle: copy.numberLinkResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = NumberLinkTier.values[index];
        return copy.numberLinkScope(tier.rounds, tier.size, tier.pairs);
      },
      practice: () => NumberLinkRun(NumberLinkDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeNumberLink,
        latest: store.latestNumberLink,
        start: (seed, tier) => store.startNumberLink(
          seed: seed,
          tier: NumberLinkTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberLink(session, action, activeMs: elapsed),
        saveTime: store.saveNumberLinkTime,
        discard: store.discardNumberLink,
      ),
    );
  }
}

/// Bright enough for dark numbers; the numbers tell the pairs apart.
const _pairColours = [
  Color(0xffff9c94),
  Color(0xff8accff),
  Color(0xff8fe3a4),
  Color(0xffffd23f),
  Color(0xffd0a9ff),
  Color(0xff86e5dc),
  Color(0xffffb3dc),
];

PlayRound _play(
  BuildContext context,
  NumberLinkRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final n = puzzle.size, pairs = puzzle.ends.length;
  final linked = [
    for (var p = 1; p <= pairs; p++)
      if (run.linked(p)) p,
  ].length;
  Color colour(int pair) => _pairColours[(pair - 1) % _pairColours.length];
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.numberLinkStatus(linked, pairs),
    solved: copy.gridSolved,
    failed: copy.numberLinkChecked,
    check: (copy.gridCheck, NumberLinkRun.checkAction),
    quiet: [
      (copy.gridUndo, NumberLinkRun.undoAction),
      (copy.gridRestart, NumberLinkRun.restartAction),
    ],
    minBoard: n * 46 + 14,
    board: (send, press) => LinkBoard(
      size: n,
      drag: true,
      ends: {
        for (var i = 0; i < n * n; i++)
          if (puzzle.endAt(i) != 0)
            i: CellText('${puzzle.endAt(i)}', PlayTone.onFace, size: .95),
      },
      paths: [
        for (final MapEntry(key: pair, value: cells) in run.paths.entries)
          (color: colour(pair), cells: cells),
      ],
      active: {
        for (var i = 0; i < n * n; i++)
          if (run.active != null &&
              !run.reviewing &&
              puzzle.endAt(i) == run.active)
            i,
      },
      verdict: run.reviewing
          ? (i) => puzzle.endAt(i) == 0 ? null : run.linked(puzzle.endAt(i))
          : null,
      boardLabel: copy.gridBoard(n, n),
      label: (i) => copy.gridCellLabel(
        i ~/ n + 1,
        i % n + 1,
        puzzle.endAt(i) != 0
            ? copy.numberLinkEnd(puzzle.endAt(i))
            : run.ownerOf(i) != 0
            ? copy.numberLinkPath(run.ownerOf(i))
            : copy.gridEmpty,
      ),
      onCell: run.reviewing ? null : (i) => send(NumberLinkRun.cellAction(i)),
    ),
  );
}
