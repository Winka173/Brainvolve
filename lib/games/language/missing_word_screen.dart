import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'missing_word_rules.dart';
import 'missing_word_session.dart';

class MissingWordScreen extends StatelessWidget {
  const MissingWordScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MissingWordStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MissingWordRun,
      MissingWordSession,
      MissingWordConflict
    >(
      initialSeed: initialSeed,
      title: copy.missingWordTitle,
      introduction: copy.missingWordIntro,
      resultTitle: copy.missingWordResult,
      resultSummary: (copy, run) =>
          copy.missingWordSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MissingWordTier.values[index];
        return copy.missingWordScope(tier.rounds, tier.choices);
      },
      practice: MissingWordRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _GapBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeMissingWord,
        latest: store.latestMissingWord,
        start: (seed, tier) => store.startMissingWord(
          seed: seed,
          tier: MissingWordTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMissingWord(session, action, activeMs: elapsed),
        saveTime: store.saveMissingWordTime,
        discard: store.discardMissingWord,
      ),
    );
  }
}

class _GapBoard extends StatelessWidget {
  const _GapBoard(this.run, this.submit);

  final MissingWordRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final question = run.puzzle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.missingWordPrompt
              : run.correct
              ? copy.languageChoiceCorrect
              : copy.languageChoiceIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.languageWord(question.item.sentence),
          excludeSemantics: true,
          child: Text(
            question.item.sentence,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, choice) in question.choices.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ChoiceMark(
              reviewing: run.reviewing,
              answer: i == question.answerIndex,
              chosen: i == run.selected,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: run.reviewing && i == question.answerIndex
                      ? colors.primaryContainer
                      : run.reviewing && i == run.selected
                      ? colors.errorContainer
                      : null,
                  disabledBackgroundColor:
                      run.reviewing && i == question.answerIndex
                      ? colors.primaryContainer
                      : run.reviewing && i == run.selected
                      ? colors.errorContainer
                      : null,
                ),
                onPressed: run.canApply(LanguageChoiceRun.answerAction(i))
                    ? () => submit(LanguageChoiceRun.answerAction(i))
                    : null,
                child: Text('${i + 1}. $choice', textAlign: TextAlign.center),
              ),
            ),
          ),
        if (run.reviewing)
          Text(
            copy.missingWordAnswer(
              question.item.sentence.replaceFirst('___', question.item.answer),
            ),
          ),
      ],
    );
  }
}
