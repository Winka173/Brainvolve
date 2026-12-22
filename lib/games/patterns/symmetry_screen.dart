import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'symmetry_rules.dart';
import 'symmetry_session.dart';

class SymmetryScreen extends StatelessWidget {
  const SymmetryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymmetryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<SymmetryRun, SymmetrySession, SymmetryConflict>(
      initialSeed: initialSeed,
      title: copy.symmetryTitle,
      introduction: copy.symmetryIntro,
      resultTitle: copy.symmetryResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SymmetryTier.values[index];
        return copy.symmetryScope(tier.rounds, tier.size, tier.axes.length);
      },
      practice: () => SymmetryRun(SymmetryDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSymmetry,
        latest: store.latestSymmetry,
        start: (seed, tier) =>
            store.startSymmetry(seed: seed, tier: SymmetryTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveSymmetry(session, action, activeMs: elapsed),
        saveTime: store.saveSymmetryTime,
        discard: store.discardSymmetry,
      ),
    );
  }
}

String axisName(AppLocalizations copy, MirrorAxis axis) => switch (axis) {
  MirrorAxis.vertical => copy.symmetryVertical,
  MirrorAxis.horizontal => copy.symmetryHorizontal,
  MirrorAxis.diagonal => copy.symmetryDiagonal,
};

/// Filled cells as row and column numbers, for screen readers.
String cellList(Set<Cell> cells) =>
    (cells.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2))
        .map((c) => '${c.$1 + 1}-${c.$2 + 1}')
        .join(' ');

PlayRound _play(
  BuildContext context,
  SymmetryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final axis = axisName(copy, puzzle.axis);
  final line = switch (puzzle.axis) {
    MirrorAxis.vertical => (const Offset(.5, 0), const Offset(.5, 1)),
    MirrorAxis.horizontal => (const Offset(0, .5), const Offset(1, .5)),
    MirrorAxis.diagonal => (Offset.zero, const Offset(1, 1)),
  };
  // The half that was given is paler, so the eye goes to the other one.
  Widget grid(Set<Cell> added, Color ink) => CellsPicture(
    rows: puzzle.size,
    columns: puzzle.size,
    ink: ink,
    mirror: line,
    shade: (r, c) => added.contains((r, c))
        ? 1
        : puzzle.shown.contains((r, c))
        ? .55
        : 0,
  );
  return pickRound(
    context,
    ask: PlayAsk(copy.symmetryPrompt(axis)),
    right: PlayAsk(copy.symmetryCorrect),
    wrong: PlayAsk(copy.symmetryIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: SymmetryRun.answerAction,
      pad: .06,
      label: (index) => copy.symmetryChoice(
        copy.shapeTransformationOption(index + 1),
        cellList(puzzle.choices[index]),
      ),
      content: (index, ink) => grid(puzzle.choices[index], ink),
      stimulus: PlayStimulus(
        aspect: 1.5,
        least: 150,
        label: copy.symmetryGiven(axis, cellList(puzzle.shown)),
        child: Builder(
          builder: (context) => grid(
            run.reviewing ? puzzle.answer : const {},
            PlayTheme.of(context).ink,
          ),
        ),
      ),
    ),
  );
}
