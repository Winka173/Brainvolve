import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'equation_builder_rules.dart';
import 'target_number_rules.dart';
import 'target_number_session.dart';

class TargetNumberScreen extends StatelessWidget {
  const TargetNumberScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TargetNumberStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TargetNumberRun,
      TargetNumberSession,
      TargetNumberConflict
    >(
      initialSeed: initialSeed,
      title: copy.targetNumberTitle,
      introduction: copy.targetNumberIntro,
      resultTitle: copy.targetNumberResult,
      resultSummary: (copy, run) =>
          copy.targetNumberSummary(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = TargetNumberTier.values[index];
        return copy.targetNumberScope(
          tier.rounds,
          tier.tiles,
          tier.operationCount,
        );
      },
      practice: () => TargetNumberRun(TargetNumberDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeTargetNumber,
        latest: store.latestTargetNumber,
        start: (seed, tier) => store.startTargetNumber(
          seed: seed,
          tier: TargetNumberTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTargetNumber(session, action, activeMs: elapsed),
        saveTime: store.saveTargetNumberTime,
        discard: store.discardTargetNumber,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  TargetNumberRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final target = targetNumberLabel(run.puzzle.target);
  VoidCallback? send(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  if (run.reviewing) {
    final answer = run.answer!;
    return [
      ChoiceHeading(
        run.correct
            ? copy.targetNumberHit(target)
            : copy.targetNumberMiss(target, targetNumberLabel(answer.value)),
      ),
      const SizedBox(height: 8),
      _ExpressionReview(copy.targetNumberYourCalculation, answer),
      if (!run.correct) ...[
        const SizedBox(height: 7),
        _ExpressionReview(copy.targetNumberExample, run.puzzle.witness),
      ],
    ];
  }
  final lanes = run.lanes;
  final first = run.first;
  final second = run.second;
  final theme = Theme.of(context);
  return [
    ChoiceHeading(copy.targetNumberGoal(target)),
    const SizedBox(height: 5),
    Text(switch ((first, second)) {
      (_, _) when run.answer != null => copy.targetNumberReady,
      (null, _) => copy.targetNumberChooseFirst,
      (_, null) => copy.targetNumberChooseSecond(
        targetNumberLabel(lanes[first!]!.value),
      ),
      (final a?, final b?) => copy.targetNumberChooseOperation(
        targetNumberLabel(lanes[a]!.value),
        targetNumberLabel(lanes[b]!.value),
      ),
    }),
    const SizedBox(height: 9),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (lane, expression) in lanes.indexed)
          if (expression != null)
            _Operand(
              key: ValueKey(lane),
              label: copy.targetNumberOperand(
                lane + 1,
                targetNumberLabel(expression.value),
              ),
              expression: expression,
              order: first == lane
                  ? 1
                  : second == lane
                  ? 2
                  : null,
              onPressed: send(TargetNumberRun.tileAction(lane)),
            ),
      ],
    ),
    if (run.remaining > 1) ...[
      const SizedBox(height: 10),
      Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          for (final operation in run.puzzle.tier.operators)
            Tooltip(
              excludeFromSemantics: true,
              message: _operationName(copy, operation),
              child: OutlinedButton(
                onPressed: send(TargetNumberRun.operationAction(operation)),
                child: Semantics(
                  label: _operationName(copy, operation),
                  excludeSemantics: true,
                  child: Text(
                    operation.symbol,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
            ),
        ],
      ),
      if (run.puzzle.tier == TargetNumberTier.advanced &&
          second != null &&
          lanes[second]!.value.numerator == BigInt.zero)
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Text(copy.targetNumberZeroDivisor),
        ),
    ],
    const SizedBox(height: 9),
    TextButton(
      onPressed: send(TargetNumberRun.undoAction),
      child: Text(copy.targetNumberUndo),
    ),
    FilledButton(
      onPressed: send(TargetNumberRun.checkAction),
      child: Text(copy.targetNumberCheck),
    ),
  ];
}

String _operationName(AppLocalizations copy, EquationOperator operation) =>
    switch (operation) {
      EquationOperator.add => copy.targetNumberAdd,
      EquationOperator.subtract => copy.targetNumberSubtract,
      EquationOperator.multiply => copy.targetNumberMultiply,
      EquationOperator.divide => copy.targetNumberDivide,
    };

class _Operand extends StatelessWidget {
  const _Operand({
    super.key,
    required this.label,
    required this.expression,
    required this.order,
    required this.onPressed,
  });

  final String label;
  final TargetExpression expression;
  final int? order;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final copy = AppLocalizations.of(context);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(74, 52),
        backgroundColor: order == null
            ? null
            : theme.colorScheme.secondaryContainer,
        foregroundColor: order == null
            ? null
            : theme.colorScheme.onSecondaryContainer,
      ),
      onPressed: onPressed,
      child: Semantics(
        label: order == null ? label : copy.targetNumberSelected(label, order!),
        selected: order != null,
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (order case final rank?)
              Text(
                copy.targetNumberRank(rank),
                style: theme.textTheme.labelSmall,
              ),
            Text(
              targetNumberLabel(expression.value),
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (!expression.isLeaf)
              Text(
                expression.label,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

class _ExpressionReview extends StatelessWidget {
  const _ExpressionReview(this.title, this.expression);

  final String title;
  final TargetExpression expression;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 5),
          Text('${expression.label} = ${targetNumberLabel(expression.value)}'),
        ],
      ),
    ),
  );
}
