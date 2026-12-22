import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'raised_glyphs.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'pattern_matrix_board.dart';
import 'pattern_matrix_rules.dart';
import 'shape_sequence_rules.dart';
import 'shape_sequence_session.dart';

class ShapeSequenceScreen extends StatelessWidget {
  const ShapeSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ShapeSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ShapeSequenceRun,
      ShapeSequenceSession,
      ShapeSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.shapeSequenceTitle,
      introduction: copy.shapeSequenceIntro,
      resultTitle: copy.shapeSequenceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ShapeSequenceTier.values[index];
        return copy.shapeSequenceScope(tier.rounds, tier.traits);
      },
      practice: () => ShapeSequenceRun(const ShapeSequenceDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeShapeSequence,
        latest: store.latestShapeSequence,
        start: (seed, tier) => store.startShapeSequence(
          seed: seed,
          tier: ShapeSequenceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveShapeSequence(session, action, activeMs: elapsed),
        saveTime: store.saveShapeSequenceTime,
        discard: store.discardShapeSequence,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ShapeSequenceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final shown = puzzle.shown;
  String describe(PatternTile tile) =>
      describePatternTile(copy, tile, puzzle.showFill);
  return pickRound(
    context,
    ask: PlayAsk(
      copy.shapeSequencePrompt,
      note: copy.shapeSequenceRhythm(puzzle.rhythm.name),
    ),
    wrong: PlayAsk(
      copy.shapeSequenceWhy(describe(puzzle.options[puzzle.answerIndex])),
      note: copy.shapeSequenceRhythm(puzzle.rhythm.name),
    ),
    said: run.correct
        ? copy.shapeSequenceRight(puzzle.answerIndex + 1)
        : copy.shapeSequenceWrong(
            (run.selected ?? 0) + 1,
            puzzle.answerIndex + 1,
          ),
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) =>
          copy.shapeSequenceOption(index + 1, describe(puzzle.options[index])),
      pad: 0,
      content: (index, ink) =>
          RaisedGlyphs(puzzle.options[index], ink, usesFill: puzzle.showFill),
      stimulus: PlayStimulus(
        aspect: 1.9,
        label: [
          for (final (index, tile) in shown.indexed)
            copy.shapeSequenceShown(index + 1, describe(tile)),
          copy.shapeSequenceMissing,
        ].join('; '),
        child: PlayCells(
          count: shown.length + 1,
          gap: shown.length,
          known: run.reviewing,
          pad: 0,
          builder: (index) => RaisedGlyphs(
            index < shown.length
                ? shown[index]
                : puzzle.options[puzzle.answerIndex],
            PlayTone.onFace,
            usesFill: puzzle.showFill,
          ),
        ),
      ),
    ),
  );
}
