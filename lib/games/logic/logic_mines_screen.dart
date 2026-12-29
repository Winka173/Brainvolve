import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';
import 'logic_mines_rules.dart';
import 'logic_mines_session.dart';

class LogicMinesScreen extends StatelessWidget {
  const LogicMinesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final LogicMinesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LogicMinesRun,
      LogicMinesSession,
      LogicMinesConflict
    >(
      initialSeed: initialSeed,
      title: copy.logicMinesTitle,
      introduction: copy.logicMinesIntro,
      resultTitle: copy.logicMinesResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = LogicMinesTier.values[index];
        return copy.logicMinesScope(tier.rounds, tier.size, tier.mines);
      },
      practice: () => GridPuzzleRun(LogicMinesDeck.practice().puzzles),
      playRound: (context, run, act) => gridPuzzleRound(
        context,
        run,
        act,
        _look,
        prompt: copy.logicMinesPrompt(
          run.puzzle.mineCells.length,
          run.cells.where((v) => v == LogicMinesPuzzle.flag).length,
        ),
      ),
      actions: (
        active: store.activeLogicMines,
        latest: store.latestLogicMines,
        start: (seed, tier) => store.startLogicMines(
          seed: seed,
          tier: LogicMinesTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveLogicMines(session, action, activeMs: elapsed),
        saveTime: store.saveLogicMinesTime,
        discard: store.discardLogicMines,
      ),
    );
  }
}

/// Dark enough for the pale cells they stand on.
const _numberColours = [
  Color(0xff1d4ed8),
  Color(0xff166534),
  Color(0xffb91c1c),
  Color(0xff6d28d9),
  Color(0xff92400e),
  Color(0xff0e7490),
  Color(0xff111827),
  Color(0xff4b5563),
];

final _look = GridLook<LogicMinesPuzzle>(
  cell: (tone, p, cell, value) {
    if (!p.blank.contains(cell)) {
      final n = p.number(cell);
      return PlayCell.given(
        content: n == 0
            ? null
            : (_) => CellText('$n', _numberColours[(n - 1).clamp(0, 7)]),
      );
    }
    return switch (value) {
      LogicMinesPuzzle.flag => PlayCell(
        face: PlayTone.lit,
        value: 1,
        content: (ink) => CellIcon(Icons.flag_rounded, ink),
      ),
      LogicMinesPuzzle.safe => PlayCell(
        face: tone.faces[1],
        value: 2,
        content: (ink) => CellIcon(Icons.circle, ink, size: .24),
      ),
      _ => PlayCell(face: tone.faces[1]),
    };
  },
  cellLabel: (copy, p, cell, value) => copy.gridCellLabel(
    cell ~/ p.cols + 1,
    cell % p.cols + 1,
    !p.blank.contains(cell)
        ? copy.logicMinesNumber(p.number(cell))
        : switch (value) {
            LogicMinesPuzzle.flag => copy.logicMinesFlag,
            LogicMinesPuzzle.safe => copy.logicMinesSafe,
            _ => copy.gridEmpty,
          },
  ),
);
