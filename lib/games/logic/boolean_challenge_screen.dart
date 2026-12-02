import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'boolean_challenge_rules.dart';
import 'boolean_challenge_session.dart';

class BooleanChallengeScreen extends StatelessWidget {
  const BooleanChallengeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BooleanChallengeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BooleanChallengeRun,
      BooleanChallengeSession,
      BooleanChallengeConflict
    >(
      initialSeed: initialSeed,
      title: copy.booleanChallengeTitle,
      introduction: copy.booleanChallengeIntro,
      resultTitle: copy.booleanChallengeResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BooleanChallengeTier.values[index];
        return copy.booleanChallengeScope(tier.rounds, tier.variables);
      },
      practice: () =>
          BooleanChallengeRun(const BooleanChallengeDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeBooleanChallenge,
        latest: store.latestBooleanChallenge,
        start: (seed, tier) => store.startBooleanChallenge(
          seed: seed,
          tier: BooleanChallengeTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBooleanChallenge(session, action, activeMs: elapsed),
        saveTime: store.saveBooleanChallengeTime,
        discard: store.discardBooleanChallenge,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  BooleanChallengeRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final expression = _format(copy, puzzle.expression);
  final steps = _operations(puzzle.expression).toList();
  final operators = steps
      .whereType<BooleanOperation>()
      .map((step) => step.operator)
      .toSet();
  return [
    ChoiceHeading(copy.booleanChallengeQuestion),
    const SizedBox(height: 10),
    Wrap(
      spacing: 7,
      runSpacing: 6,
      children: [
        for (var index = 0; index < puzzle.variables; index++)
          _Assignment(
            copy.booleanChallengeValue(
              _variable(index),
              _answer(copy, BooleanVariable(index).evaluate(puzzle.assignment)),
            ),
          ),
      ],
    ),
    const SizedBox(height: 12),
    DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          expression,
          style: theme.textTheme.titleLarge?.copyWith(height: 1.4),
        ),
      ),
    ),
    if (!run.reviewing) ...[
      if (operators.contains(BooleanOperator.xor) ||
          operators.contains(BooleanOperator.implies)) ...[
        const SizedBox(height: 6),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(copy.booleanChallengeRules),
          expandedAlignment: AlignmentDirectional.centerStart,
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (operators.contains(BooleanOperator.xor))
              Text(copy.booleanChallengeXorHelp),
            if (operators.contains(BooleanOperator.implies))
              Text(copy.booleanChallengeImpliesHelp),
          ],
        ),
      ],
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final truth in [true, false])
            OutlinedButton(
              onPressed: act == null ? null : () => act(truth ? '0' : '1'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(76, 50)),
              child: Text(_answer(copy, truth)),
            ),
        ],
      ),
    ],
    if (run.reviewing) ...[
      const SizedBox(height: 15),
      ChoiceHeading(
        copy.booleanChallengeExpected(_answer(copy, puzzle.answerIndex == 0)),
      ),
      if (!run.correct)
        Text(copy.booleanChallengePicked(_answer(copy, run.selected == 0))),
      const SizedBox(height: 10),
      for (final step in steps)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            copy.booleanChallengeValue(
              _format(copy, step),
              _answer(copy, step.evaluate(puzzle.assignment)),
            ),
          ),
        ),
    ],
  ];
}

class _Assignment extends StatelessWidget {
  const _Assignment(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        child: Text(value, style: theme.textTheme.labelLarge),
      ),
    );
  }
}

String _variable(int index) => String.fromCharCode(65 + index);

String _answer(AppLocalizations copy, bool value) =>
    value ? copy.booleanChallengeTrue : copy.booleanChallengeFalse;

String _symbol(AppLocalizations copy, BooleanOperator value) => switch (value) {
  BooleanOperator.and => copy.booleanChallengeAnd,
  BooleanOperator.or => copy.booleanChallengeOr,
  BooleanOperator.xor => copy.booleanChallengeXor,
  BooleanOperator.implies => copy.booleanChallengeImplies,
};

String _format(
  AppLocalizations copy,
  BooleanExpression expression,
) => switch (expression) {
  BooleanVariable(:final index) => _variable(index),
  BooleanNot(:final child) =>
    '${copy.booleanChallengeNot} ${_format(copy, child)}',
  BooleanOperation(:final operator, :final left, :final right) =>
    '(${_format(copy, left)} ${_symbol(copy, operator)} ${_format(copy, right)})',
};

Iterable<BooleanExpression> _operations(BooleanExpression expression) sync* {
  switch (expression) {
    case BooleanVariable():
      break;
    case BooleanNot(:final child):
      yield* _operations(child);
      yield expression;
    case BooleanOperation(:final left, :final right):
      yield* _operations(left);
      yield* _operations(right);
      yield expression;
  }
}
