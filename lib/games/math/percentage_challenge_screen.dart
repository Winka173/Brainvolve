import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'percentage_challenge_rules.dart';
import 'percentage_challenge_session.dart';

class PercentageChallengeScreen extends StatelessWidget {
  const PercentageChallengeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PercentageChallengeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PercentageChallengeRun,
      PercentageChallengeSession,
      PercentageChallengeConflict
    >(
      initialSeed: initialSeed,
      title: copy.percentageChallengeTitle,
      introduction: copy.percentageChallengeIntro,
      resultTitle: copy.percentageChallengeResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = PercentageChallengeTier.values[index];
        return switch (tier) {
          PercentageChallengeTier.starter =>
            copy.percentageChallengeScopeStarter(tier.rounds),
          PercentageChallengeTier.standard =>
            copy.percentageChallengeScopeStandard(tier.rounds),
          PercentageChallengeTier.advanced =>
            copy.percentageChallengeScopeAdvanced(tier.rounds),
        };
      },
      practice: () =>
          PercentageChallengeRun(const PercentageChallengeDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePercentageChallenge,
        latest: store.latestPercentageChallenge,
        start: (seed, tier) => store.startPercentageChallenge(
          seed: seed,
          tier: PercentageChallengeTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePercentageChallenge(session, action, activeMs: elapsed),
        saveTime: store.savePercentageChallengeTime,
        discard: store.discardPercentageChallenge,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  PercentageChallengeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final question = run.question;
  final review = run.reviewing;
  final suffix = question.asksForRate ? '%' : '';
  final wording = switch (question.form) {
    PercentageForm.portion => copy.percentageChallengePortion(
      question.known,
      question.amount,
    ),
    PercentageForm.increase => copy.percentageChallengeIncrease(
      question.amount,
      question.known,
    ),
    PercentageForm.decrease => copy.percentageChallengeDecrease(
      question.amount,
      question.known,
    ),
    PercentageForm.rate => copy.percentageChallengeRate(
      question.known,
      question.amount,
    ),
    PercentageForm.beforeIncrease => copy.percentageChallengeBeforeIncrease(
      question.amount,
      question.known,
    ),
    PercentageForm.beforeDecrease => copy.percentageChallengeBeforeDecrease(
      question.amount,
      question.known,
    ),
  };
  final formatted = PercentageChallengeRun.format(
    question.roundedHundredths,
    copy.percentageChallengeSeparator,
  );

  final separator = copy.percentageChallengeSeparator;
  final draft = run.draft.replaceAll('.', separator);
  final exact = question.value.denominator == BigInt.one;
  return PlayRound(
    ask: PlayAsk(wording, note: copy.percentageChallengeRounding),
    said: review
        ? saidVerdict(
            context,
            run.correct,
            copy.percentageChallengeAnswer('$formatted$suffix'),
          )
        : null,
    minBoard: NumberStage.least(cue: false),
    action: FilledButton(
      onPressed: act != null && run.canApply(PercentageChallengeRun.checkAction)
          ? () => act(PercentageChallengeRun.checkAction)
          : null,
      child: Text(copy.percentageChallengeCheck, textAlign: TextAlign.center),
    ),
    board: NumberStage(
      run: run,
      send: act,
      can: run.canApply,
      face: PlayTheme.of(context).face(run.round),
      slots: [
        TypeSlot(
          text: draft.isEmpty ? '' : '$draft$suffix',
          label: draft.isEmpty
              ? copy.percentageChallengeBlank
              : copy.percentageChallengeDraft('$draft$suffix'),
          active: !review,
          right: review ? run.correct : null,
          answer: '$formatted$suffix',
        ),
      ],
      erase: PercentageChallengeRun.eraseAction,
      eraseLabel: copy.percentageChallengeDelete,
      check: PercentageChallengeRun.checkAction,
      extra: (
        action: PercentageChallengeRun.decimalAction,
        text: separator,
        label: copy.percentageChallengeDecimal,
        keys: {
          LogicalKeyboardKey.period,
          LogicalKeyboardKey.comma,
          LogicalKeyboardKey.numpadDecimal,
        },
      ),
      review: review && !run.correct
          ? SingleChildScrollView(
              child: PlayLines([
                '${question.calculation} = ${question.value}',
                copy.percentageChallengeAnswer('$formatted$suffix'),
                if (!exact) copy.percentageChallengeRounding,
                copy.percentageChallengePicked('$draft$suffix'),
              ]),
            )
          : null,
    ),
  );
}
