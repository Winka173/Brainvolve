import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/flash_compare_screen.dart';
import 'hidden_rule_rules.dart';
import 'hidden_rule_session.dart';

class HiddenRuleScreen extends StatelessWidget {
  const HiddenRuleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final HiddenRuleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      HiddenRuleRun,
      HiddenRuleSession,
      HiddenRuleConflict
    >(
      initialSeed: initialSeed,
      title: copy.hiddenRuleTitle,
      introduction: copy.hiddenRuleIntro,
      resultTitle: copy.hiddenRuleResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = HiddenRuleTier.values[index];
        return switch (tier.grammar) {
          RuleGrammar.single => copy.hiddenRuleScopeSingle(tier.rounds),
          RuleGrammar.both => copy.hiddenRuleScopeBoth(tier.rounds),
          RuleGrammar.either => copy.hiddenRuleScopeEither(tier.rounds),
        };
      },
      practice: () => HiddenRuleRun(HiddenRuleDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _RuleBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeHiddenRule,
        latest: store.latestHiddenRule,
        start: (seed, tier) => store.startHiddenRule(
          seed: seed,
          tier: HiddenRuleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveHiddenRule(session, action, activeMs: elapsed),
        saveTime: store.saveHiddenRuleTime,
        discard: store.discardHiddenRule,
      ),
    );
  }
}

class _SmallCard extends StatelessWidget {
  const _SmallCard(this.card);

  final FlashCard card;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 62,
    height: 66,
    child: FittedBox(child: FlashCardView(card)),
  );
}

class _RuleBoard extends StatelessWidget {
  const _RuleBoard(this.run, this.submit);

  final HiddenRuleRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    String list(List<FlashCard> cards) =>
        cards.map((card) => cardName(copy, card)).join('; ');
    Widget row(String title, List<FlashCard> cards) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final card in cards) _SmallCard(card)],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.hiddenRulePrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.hiddenRuleEvidence(
            list(puzzle.follow),
            list(puzzle.breaks),
          ),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row(copy.hiddenRuleFollowTitle, puzzle.follow),
              const SizedBox(height: 8),
              row(copy.hiddenRuleBreakTitle, puzzle.breaks),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (index, card) in puzzle.choices.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: _Choice(
                  run: run,
                  index: index,
                  card: card,
                  submit: submit,
                ),
              ),
          ],
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.card,
    required this.submit,
  });

  final HiddenRuleRun run;
  final int index;
  final FlashCard card;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = HiddenRuleRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: '$title. ${cardName(copy, card)}',
        child: Column(
          children: [Text(title), const SizedBox(height: 4), _SmallCard(card)],
        ),
      ),
    );
  }
}
