import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'word_builder_rules.dart';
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
      WordBoard.languages,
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  WordLadderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  final ladder = run.ladder;
  final step = run.current;
  final input = run.reviewing ? null : act;
  Widget rung(String word, {required bool target, required int index}) {
    final box = Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: target ? scheme.tertiaryContainer : scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        word.toUpperCase(),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 4,
          color: target
              ? scheme.onTertiaryContainer
              : scheme.onPrimaryContainer,
        ),
      ),
    );
    if (Motion.still(context) || target) return box;
    // Each new rung drops in from above.
    return TweenAnimationBuilder<double>(
      key: ValueKey('rung-${run.round}-$index'),
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, MotionToken.fastSpatial),
      curve: MotionToken.fastSpatial.curve,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, -16 * (1 - t)),
        child: Opacity(opacity: t.clamp(0, 1), child: child),
      ),
      child: box,
    );
  }

  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.wordLadderClimbed : copy.wordLadderReached)
            : copy.wordLadderGoal(
                ladder.target.toUpperCase(),
                ladder.steps.length - run.step,
              ),
      ),
    ),
    if (run.lastRight == false && !run.reviewing)
      Text(copy.wordLadderMissed, style: TextStyle(color: scheme.error)),
    const SizedBox(height: 8),
    if (!run.reviewing) rung(ladder.target, target: true, index: -1),
    if (!run.reviewing) Icon(Icons.more_vert_rounded, color: scheme.outline),
    for (final (i, word) in run.climbed.reversed.indexed)
      rung(
        word,
        target: run.reviewing && i == 0,
        index: run.climbed.length - i,
      ),
    if (step != null) ...[
      const SizedBox(height: 12),
      ChoiceHeading(copy.wordLadderNext(step.from.toUpperCase())),
      const SizedBox(height: 8),
      for (final (i, option) in step.options.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: OutlinedButton(
            onPressed: input != null && run.canApply('$i')
                ? () => input('$i')
                : null,
            child: Text(option.toUpperCase()),
          ),
        ),
    ],
  ];
}
