import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'buffered_number_input.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  PercentageChallengeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final question = run.question;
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
  return [
    DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        border: Border.all(color: colors.primary),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Semantics(
          header: true,
          child: Text(
            wording,
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: 10),
    if (run.reviewing) ...[
      Text(copy.percentageChallengeAnswer('$formatted$suffix')),
      const SizedBox(height: 5),
      Text(
        '${question.calculation} = ${question.value}',
        style: theme.textTheme.titleMedium,
      ),
      if (question.value.denominator != BigInt.one)
        Text(copy.percentageChallengeRounding),
      if (!run.correct)
        Text(
          copy.percentageChallengePicked(
            '${run.draft.replaceAll('.', copy.percentageChallengeSeparator)}$suffix',
          ),
        ),
    ] else ...[
      Text(copy.percentageChallengeRounding),
      const SizedBox(height: 8),
      _Entry(run: run, act: act),
    ],
  ];
}

class _Entry extends StatelessWidget {
  const _Entry({required this.run, required this.act});

  final PercentageChallengeRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) => BufferedNumberInput(
    run: run,
    send: act,
    builder: (context, queue) {
      final copy = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final separator = copy.percentageChallengeSeparator;
      final value = run.draft.replaceAll('.', separator);
      VoidCallback? dispatch(String action) =>
          act != null && run.canApply(action) ? () => queue(action) : null;
      final check = dispatch(PercentageChallengeRun.checkAction);
      return CallbackShortcuts(
        bindings: {
          ...digitBindings(queue),
          for (final key in [
            LogicalKeyboardKey.period,
            LogicalKeyboardKey.comma,
            LogicalKeyboardKey.numpadDecimal,
          ])
            SingleActivator(key): () =>
                queue(PercentageChallengeRun.decimalAction),
          const SingleActivator(LogicalKeyboardKey.backspace): () =>
              queue(PercentageChallengeRun.eraseAction),
          const SingleActivator(LogicalKeyboardKey.enter): ?check,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): ?check,
        },
        child: Focus(
          autofocus: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(11),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      value.isEmpty
                          ? copy.percentageChallengeBlank
                          : copy.percentageChallengeDraft(
                              run.question.asksForRate ? '$value%' : value,
                            ),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: [
                  for (var digit = 0; digit < 10; digit++)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(50, 50),
                        padding: const EdgeInsets.all(7),
                      ),
                      onPressed: dispatch('$digit'),
                      child: Text('$digit'),
                    ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(50, 50),
                    ),
                    onPressed: dispatch(PercentageChallengeRun.decimalAction),
                    child: Semantics(
                      label: copy.percentageChallengeDecimal,
                      excludeSemantics: true,
                      child: Text(separator),
                    ),
                  ),
                  TextButton(
                    onPressed: dispatch(PercentageChallengeRun.eraseAction),
                    child: Text(copy.percentageChallengeDelete),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: check,
                child: Text(copy.percentageChallengeCheck),
              ),
            ],
          ),
        ),
      );
    },
  );
}
