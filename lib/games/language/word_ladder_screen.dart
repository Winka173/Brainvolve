import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'language_pick.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'word_ladder_rules.dart';
import 'word_ladder_session.dart';
import 'language_choice.dart';

class WordLadderScreen extends StatelessWidget {
  const WordLadderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordLadderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordLadderDeck.languages,
    );
    return ChoiceTrainingScreen<
      WordLadderRun,
      WordLadderSession,
      WordLadderConflict
    >(
      initialSeed: initialSeed,
      title: copy.wordLadderTitle,
      introduction: copy.wordLadderIntro,
      resultTitle: copy.wordLadderResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.rightSteps, run.totalSteps),
      tierDescription: (index) {
        final tier = WordLadderTier.values[index];
        return copy.wordLadderScope(tier.rounds, tier.steps);
      },
      practice: () => WordLadderRun(WordLadderDeck.practice(language)),
      playRound: _play,
      actions: (
        active: store.activeWordLadder,
        latest: store.latestWordLadder,
        start: (seed, tier) => store.startWordLadder(
          seed: seed,
          tier: WordLadderTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveWordLadder(session, action, activeMs: elapsed),
        saveTime: store.saveWordLadderTime,
        discard: store.discardWordLadder,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  WordLadderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final ladder = run.ladder;
  final direction = wordDirection(run.deck.language);
  // Once the top is reached the last step stays, graded.
  final step = run.current ?? ladder.steps.last;
  final missed = run.lastRight == false ? copy.wordLadderMissed : null;
  PlayAsk goal(int left, String from, String? line) => PlayAsk(
    copy.wordLadderGoal(ladder.target.toUpperCase(), left),
    note: copy.wordLadderNext(from.toUpperCase()),
    line: line,
  );
  final reached = PlayAsk(
    run.correct ? copy.wordLadderClimbed : copy.wordLadderReached,
    note: missed,
  );
  return pickRound(
    context,
    ask: goal(ladder.steps.length - run.step, step.from, missed),
    asks: [goal(ladder.steps.length, ladder.start, copy.wordLadderMissed)],
    right: reached,
    wrong: reached,
    said: run.correct ? copy.wordLadderClimbed : copy.wordLadderReached,
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: step.options.length,
      answer: step.answer,
      selected: run.reviewing ? run.lastPick : null,
      label: (index) => step.options[index].toUpperCase(),
      text: (index) => step.options[index].toUpperCase(),
      textDirection: direction,
      share: .5,
      stimulus: PlayStimulus(
        aspect: 6.4 / (ladder.path.length + .6),
        least: ladder.path.length * 26 + 20,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Column(
          children: [
            for (final (i, word) in ladder.path.indexed.toList().reversed)
              Expanded(
                child: _Rung(
                  word.toUpperCase(),
                  // The target is known from the start.
                  known: i <= run.step || i == ladder.path.length - 1,
                  here: i == run.step,
                  direction: direction,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// One word of the ladder: letters where it is known, empty places where it
/// is still to be climbed.
class _Rung extends StatelessWidget {
  const _Rung(
    this.word, {
    required this.known,
    required this.here,
    required this.direction,
  });

  final String word;
  final bool known, here;
  final TextDirection direction;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    return Semantics(
      container: true,
      label: known ? word : null,
      selected: here ? true : null,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          textDirection: direction,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final letter in word.characters)
              Flexible(
                child: AspectRatio(
                  aspectRatio: 1.15,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: known
                        ? CellPiece(
                            radius: 7,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(7),
                                border: here
                                    ? Border.all(
                                        color: PlayTone.onFace,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: FigureText(
                                  letter,
                                  PlayTone.onFace,
                                  size: 26,
                                ),
                              ),
                            ),
                          )
                        : DecoratedBox(
                            decoration: BoxDecoration(
                              color: tone.ground,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const SizedBox.expand(),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
