import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'token_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'pattern_completion_rules.dart';
import 'pattern_completion_session.dart';

class PatternCompletionScreen extends StatelessWidget {
  const PatternCompletionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PatternCompletionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PatternCompletionRun,
      PatternCompletionSession,
      PatternCompletionConflict
    >(
      initialSeed: initialSeed,
      title: copy.patternCompletionTitle,
      introduction: copy.patternCompletionIntro,
      resultTitle: copy.patternCompletionResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PatternCompletionTier.values[index];
        return copy.patternCompletionScope(tier.rounds, tier.size, tier.period);
      },
      practice: () => PatternCompletionRun(PatternCompletionDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePatternCompletion,
        latest: store.latestPatternCompletion,
        start: (seed, tier) => store.startPatternCompletion(
          seed: seed,
          tier: PatternCompletionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePatternCompletion(session, action, activeMs: elapsed),
        saveTime: store.savePatternCompletionTime,
        discard: store.discardPatternCompletion,
      ),
    );
  }
}

String patchText(AppLocalizations copy, Patch patch) =>
    patch.map((token) => categoryName(copy, token)).join(', ');

PlayRound _play(
  BuildContext context,
  PatternCompletionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final n = puzzle.size;
  return pickRound(
    context,
    ask: PlayAsk(copy.patternCompletionPrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.choices.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: PatternCompletionRun.answerAction,
      painted: true,
      label: (index) => copy.patternCompletionChoice(
        copy.shapeTransformationOption(index + 1),
        patchText(copy, puzzle.choices[index]),
      ),
      content: (index, ink) => TokenPatch(2, puzzle.choices[index]),
      share: .44,
      stimulus: PlayStimulus(
        aspect: 1.2,
        least: 200,
        label: [
          for (var r = 0; r < n; r++)
            copy.patternCompletionRowText(
              r + 1,
              [
                for (var c = 0; c < n; c++)
                  puzzle.inHole(r, c)
                      ? copy.colorPatternBlank
                      : categoryName(copy, puzzle.grid[r * n + c]),
              ].join(', '),
            ),
        ].join('; '),
        child: _Wallpaper(puzzle, known: run.reviewing),
      ),
    ),
  );
}

/// The wallpaper as cells, with the hole as one place over four of them.
class _Wallpaper extends StatelessWidget {
  const _Wallpaper(this.puzzle, {required this.known});

  final PatternCompletionPuzzle puzzle;
  final bool known;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          final n = puzzle.size;
          final unit = box.maxWidth / n;
          const hole = PatternCompletionPuzzle.hole;
          return Stack(
            children: [
              for (var i = 0; i < n * n; i++)
                if (!puzzle.inHole(i ~/ n, i % n))
                  Positioned(
                    left: i % n * unit,
                    top: i ~/ n * unit,
                    width: unit,
                    height: unit,
                    child: Padding(
                      padding: const EdgeInsets.all(1.5),
                      child: CellPiece(
                        radius: unit * .16,
                        child: TokenPicture(puzzle.grid[i]),
                      ),
                    ),
                  ),
              Positioned(
                left: puzzle.left * unit,
                top: puzzle.top * unit,
                width: hole * unit,
                height: hole * unit,
                child: Padding(
                  padding: const EdgeInsets.all(1.5),
                  child: PlayGap(
                    radius: unit * .2,
                    child: known ? TokenPatch(hole, puzzle.answer) : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
