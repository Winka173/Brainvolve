import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'token_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  HiddenRuleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  String list(List<FlashCard> cards) =>
      cards.map((card) => cardName(copy, card)).join('; ');
  return pickRound(
    context,
    ask: PlayAsk(copy.hiddenRulePrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: HiddenRuleRun.answerAction,
      painted: true,
      label: (index) =>
          '${copy.shapeTransformationOption(index + 1)}. '
          '${cardName(copy, puzzle.choices[index])}',

      content: (index, ink) => CardPicture(puzzle.choices[index]),
      share: .46,
      stimulus: PlayStimulus(
        aspect: 1.35,
        least: 180,
        label: copy.hiddenRuleEvidence(
          list(puzzle.follow),
          list(puzzle.breaks),
        ),
        child: Column(
          children: [
            Expanded(
              child: _Evidence(
                copy.hiddenRuleFollowTitle,
                puzzle.follow,
                follows: true,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _Evidence(
                copy.hiddenRuleBreakTitle,
                puzzle.breaks,
                follows: false,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Cards that keep the rule, or break it, under a line that says which.
class _Evidence extends StatelessWidget {
  const _Evidence(this.title, this.cards, {required this.follows});

  final String title;
  final List<FlashCard> cards;
  final bool follows;

  @override
  Widget build(BuildContext context) {
    final ink = PlayTheme.of(context).ink;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            VerdictMark(follows, 1, ink, 15),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                child: Text(
                  title,
                  textScaler: TextScaler.noScaling,
                  style: playText(context, 17),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Expanded(
          child: PlayCells(
            count: cards.length,
            square: false,
            maxCell: 96,
            pad: .06,
            builder: (index) => CardPicture(cards[index]),
          ),
        ),
      ],
    );
  }
}
