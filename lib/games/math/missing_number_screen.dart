import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'buffered_number_input.dart';
import 'missing_number_rules.dart';
import 'missing_number_session.dart';

class MissingNumberScreen extends StatelessWidget {
  const MissingNumberScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MissingNumberStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MissingNumberRun,
      MissingNumberSession,
      MissingNumberConflict
    >(
      initialSeed: initialSeed,
      title: copy.missingNumberTitle,
      introduction: copy.missingNumberIntro,
      resultTitle: copy.missingNumberResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = MissingNumberTier.values[index];
        return tier.signed
            ? copy.missingNumberScopeSigned(tier.rounds, tier.maximum)
            : copy.missingNumberScope(tier.rounds, tier.maximum);
      },
      practice: () => MissingNumberRun(const MissingNumberDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeMissingNumber,
        latest: store.latestMissingNumber,
        start: (seed, tier) => store.startMissingNumber(
          seed: seed,
          tier: MissingNumberTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMissingNumber(session, action, activeMs: elapsed),
        saveTime: store.saveMissingNumberTime,
        discard: store.discardMissingNumber,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MissingNumberRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final question = run.question;
  final visible = question.expression('?');
  final answer = _number(question.answer);
  final result = _number(question.result);
  return [
    ChoiceHeading(copy.missingNumberPrompt),
    const SizedBox(height: 10),
    Semantics(
      label: copy.missingNumberEquation(
        question.expression(copy.missingNumberBlank),
        result,
      ),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          border: Border.all(color: colors.primary),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Text(
            '$visible = $result',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.onPrimaryContainer,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
    const SizedBox(height: 12),
    if (run.reviewing) ...[
      Text(copy.missingNumberSolved(answer)),
      const SizedBox(height: 6),
      Text(
        '${question.solved()} = $result',
        style: theme.textTheme.titleMedium,
      ),
      if (!run.correct) ...[
        const SizedBox(height: 6),
        Text(copy.missingNumberPicked(_number(run.answer!))),
      ],
    ] else
      _Entry(run: run, act: act),
  ];
}

class _Entry extends StatelessWidget {
  const _Entry({required this.run, required this.act});

  final MissingNumberRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) => BufferedNumberInput(
    run: run,
    send: act,
    builder: (context, queue) {
      final copy = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      VoidCallback? press(String action) =>
          act != null && run.canApply(action) ? () => queue(action) : null;
      final check = press(MissingNumberRun.checkAction);
      return CallbackShortcuts(
        bindings: {
          ...digitBindings(queue),
          if (run.allowNegative) ...{
            const SingleActivator(LogicalKeyboardKey.minus): () =>
                queue(MissingNumberRun.negativeAction),
            const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
                queue(MissingNumberRun.negativeAction),
          },
          const SingleActivator(LogicalKeyboardKey.backspace): () =>
              queue(MissingNumberRun.eraseAction),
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
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(11),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      run.draft.isEmpty
                          ? copy.missingNumberBlankDraft
                          : copy.missingNumberDraft(run.draft),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: [
                  for (var digit = 0; digit < 10; digit++)
                    OutlinedButton(
                      onPressed: press('$digit'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(50, 50),
                        padding: const EdgeInsets.all(8),
                      ),
                      child: Text('$digit'),
                    ),
                  if (run.allowNegative)
                    OutlinedButton(
                      onPressed: press(MissingNumberRun.negativeAction),
                      child: Semantics(
                        label: copy.missingNumberToggleSign,
                        excludeSemantics: true,
                        child: const Text('±'),
                      ),
                    ),
                  TextButton(
                    onPressed: press(MissingNumberRun.eraseAction),
                    child: Text(copy.missingNumberDelete),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              FilledButton(
                onPressed: check,
                child: Text(copy.missingNumberCheck),
              ),
            ],
          ),
        ),
      );
    },
  );
}

String _number(int value) => value < 0 ? '−${-value}' : '$value';
