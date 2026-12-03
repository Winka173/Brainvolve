import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'buffered_number_input.dart';
import 'equation_builder_rules.dart' show EquationOperator;
import 'mental_arithmetic_rules.dart';
import 'mental_arithmetic_session.dart';

class MentalArithmeticScreen extends StatelessWidget {
  const MentalArithmeticScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MentalArithmeticStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MentalArithmeticRun,
      MentalArithmeticSession,
      MentalArithmeticConflict
    >(
      initialSeed: initialSeed,
      title: copy.mentalArithmeticTitle,
      introduction: copy.mentalArithmeticIntro,
      resultTitle: copy.mentalArithmeticResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = MentalArithmeticTier.values[index];
        return copy.mentalArithmeticScope(tier.rounds, tier.steps);
      },
      practice: () => MentalArithmeticRun(MentalArithmeticDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeMentalArithmetic,
        latest: store.latestMentalArithmetic,
        start: (seed, tier) => store.startMentalArithmetic(
          seed: seed,
          tier: MentalArithmeticTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMentalArithmetic(session, action, activeMs: elapsed),
        saveTime: store.saveMentalArithmeticTime,
        discard: store.discardMentalArithmetic,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MentalArithmeticRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final chain = run.chain;
  final next = act == null
      ? null
      : () => act(MentalArithmeticRun.nextCueAction);
  return switch (run.phase) {
    MentalArithmeticPhase.ready => [
      _CueCard(copy.mentalArithmeticOpening(_number(chain.opening))),
      const SizedBox(height: 9),
      FilledButton(onPressed: next, child: Text(copy.mentalArithmeticNext)),
    ],
    MentalArithmeticPhase.cue => [
      Text(copy.mentalArithmeticProgress(run.index + 1, chain.steps.length)),
      const SizedBox(height: 6),
      _CueCard(_step(copy, chain.steps[run.index])),
      const SizedBox(height: 9),
      FilledButton(
        onPressed: next,
        child: Text(
          run.index + 1 == chain.steps.length
              ? copy.mentalArithmeticAnswerNow
              : copy.mentalArithmeticNext,
        ),
      ),
    ],
    MentalArithmeticPhase.answer => [
      ChoiceHeading(copy.mentalArithmeticPrompt),
      const SizedBox(height: 9),
      _Entry(run: run, act: act),
    ],
    MentalArithmeticPhase.review => [
      ChoiceHeading(copy.mentalArithmeticAnswer(_number(chain.answer))),
      if (!run.correct)
        Text(copy.mentalArithmeticPicked(_number(run.submitted!))),
      const SizedBox(height: 8),
      _Review(chain: chain),
    ],
  };
}

class _CueCard extends StatelessWidget {
  const _CueCard(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        border: Border.all(color: colors.primary),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.chain});

  final MentalChain chain;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final totals = [chain.opening, ...chain.totals];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, step) in chain.steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(
              copy.mentalArithmeticReviewStep(
                index + 1,
                _number(totals[index]),
                step.operation.symbol,
                step.operand,
                _number(totals[index + 1]),
              ),
            ),
          ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.run, required this.act});

  final MentalArithmeticRun run;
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
      final check = press(MentalArithmeticRun.checkAction);
      return CallbackShortcuts(
        bindings: {
          ...digitBindings(queue),
          if (run.allowNegative) ...{
            const SingleActivator(LogicalKeyboardKey.minus): () =>
                queue(MentalArithmeticRun.negativeAction),
            const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
                queue(MentalArithmeticRun.negativeAction),
          },
          const SingleActivator(LogicalKeyboardKey.backspace): () =>
              queue(MentalArithmeticRun.eraseAction),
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
                      run.draft.isEmpty
                          ? copy.mentalArithmeticBlank
                          : copy.mentalArithmeticDraft(run.draft),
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
                      onPressed: press('$digit'),
                      child: Text('$digit'),
                    ),
                  if (run.allowNegative)
                    OutlinedButton(
                      onPressed: press(MentalArithmeticRun.negativeAction),
                      child: Semantics(
                        label: copy.missingNumberToggleSign,
                        excludeSemantics: true,
                        child: const Text('±'),
                      ),
                    ),
                  TextButton(
                    onPressed: press(MentalArithmeticRun.eraseAction),
                    child: Text(copy.missingNumberDelete),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: check,
                child: Text(copy.mentalArithmeticCheck),
              ),
            ],
          ),
        ),
      );
    },
  );
}

String _step(AppLocalizations copy, MentalStep step) =>
    switch (step.operation) {
      EquationOperator.add => copy.mentalArithmeticAdd(step.operand),
      EquationOperator.subtract => copy.mentalArithmeticSubtract(step.operand),
      EquationOperator.multiply => copy.mentalArithmeticMultiply(step.operand),
      EquationOperator.divide => copy.mentalArithmeticDivide(step.operand),
    };

String _number(int value) => value < 0 ? '−${-value}' : '$value';
