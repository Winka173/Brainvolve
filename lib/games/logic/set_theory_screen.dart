import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'set_theory_rules.dart';
import 'set_theory_session.dart';

const _symbolFonts = ['Brainvolve Math Symbols'];

class SetTheoryScreen extends StatelessWidget {
  const SetTheoryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SetTheoryStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SetTheoryRun,
      SetTheorySession,
      SetTheoryConflict
    >(
      initialSeed: initialSeed,
      title: copy.setTheoryTitle,
      introduction: copy.setTheoryIntro,
      resultTitle: copy.setTheoryResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SetTheoryTier.values[index];
        return copy.setTheoryScope(tier.rounds, tier.sets, tier.elements);
      },
      practice: () => SetTheoryRun(const SetTheoryDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeSetTheory,
        latest: store.latestSetTheory,
        start: (seed, tier) =>
            store.startSetTheory(seed: seed, tier: SetTheoryTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveSetTheory(session, action, activeMs: elapsed),
        saveTime: store.saveSetTheoryTime,
        discard: store.discardSetTheory,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SetTheoryRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final selected = puzzle.members(run.selected);
  final target = puzzle.members(puzzle.target);
  final operations = _operations(puzzle.expression).toSet();
  return [
    ChoiceHeading(copy.setTheoryQuestion),
    const SizedBox(height: 9),
    DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: colors.primaryContainer,
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Text(
          _formula(puzzle.expression),
          semanticsLabel: copy.setTheoryExpression(
            _formula(puzzle.expression),
            _spoken(copy, puzzle.expression),
          ),
          style: theme.textTheme.titleLarge?.copyWith(
            color: colors.onPrimaryContainer,
            fontFamilyFallback: _symbolFonts,
            height: 1.4,
          ),
        ),
      ),
    ),
    const SizedBox(height: 12),
    for (final (index, set) in puzzle.sets.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Text('${_set(index)} = ${_notation(copy, puzzle.members(set))}'),
      ),
    if (!run.reviewing) ...[
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(copy.setTheoryLegend),
        expandedAlignment: AlignmentDirectional.centerStart,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(copy.setTheoryUniverse),
          for (final operation in operations)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _help(copy, operation),
                style: const TextStyle(fontFamilyFallback: _symbolFonts),
              ),
            ),
        ],
      ),
      const SizedBox(height: 7),
      ChoiceHeading(copy.setTheorySelection),
      const SizedBox(height: 5),
      Text(copy.setTheorySelectedCount(selected.length)),
    ] else ...[
      const SizedBox(height: 8),
      ChoiceHeading(copy.setTheoryExpected(_notation(copy, target))),
      const SizedBox(height: 5),
      Text(
        copy.setTheoryChosen(_notation(copy, selected)),
        style: const TextStyle(fontFamilyFallback: _symbolFonts),
      ),
    ],
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (var element = 1; element <= puzzle.elements; element++)
          if (run.reviewing)
            _Verdict(
              element: element,
              picked: selected.contains(element),
              belongs: target.contains(element),
            )
          else
            MergeSemantics(
              child: Semantics(
                checked: selected.contains(element),
                child: OutlinedButton(
                  onPressed: act == null
                      ? null
                      : () => act(SetTheoryRun.toggle(element)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(57, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    backgroundColor: selected.contains(element)
                        ? colors.primaryContainer
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$element',
                        semanticsLabel: copy.setTheoryElement(element),
                      ),
                      const SizedBox(width: 3),
                      SizedBox(
                        width: 14,
                        child: selected.contains(element)
                            ? const Icon(CandyIcons.check, size: 14)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 15),
      FilledButton(
        onPressed: act == null ? null : () => act(SetTheoryRun.gradeAction),
        child: Text(copy.setTheoryCheck),
      ),
    ],
  ];
}

class _Verdict extends StatelessWidget {
  const _Verdict({
    required this.element,
    required this.picked,
    required this.belongs,
  });

  final int element;
  final bool picked;
  final bool belongs;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (status, icon) = switch ((picked, belongs)) {
      (true, true) => (copy.setTheoryIncluded, CandyIcons.check),
      (true, false) => (copy.setTheoryExtra, CandyIcons.cross),
      (false, true) => (copy.setTheoryMissing, Icons.add_rounded),
      (false, false) => (copy.setTheoryExcluded, null),
    };
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: copy.setTheoryFeedback(element, status),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          color: picked != belongs
              ? colors.errorContainer
              : picked
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$element', style: theme.textTheme.labelLarge),
              if (icon != null) ...[
                const SizedBox(width: 4),
                Icon(icon, size: 16),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _set(int index) => String.fromCharCode(65 + index);

String _notation(AppLocalizations copy, List<int> values) =>
    values.isEmpty ? copy.setTheoryEmpty : '{${values.join(', ')}}';

String _symbol(SetOperator operator) => switch (operator) {
  SetOperator.union => '∪',
  SetOperator.intersection => '∩',
  SetOperator.difference => '−',
  SetOperator.symmetricDifference => '△',
};

String _formula(SetExpression expression) => switch (expression) {
  SetReference(:final index) => _set(index),
  SetComplement(:final child) => '(U − ${_formula(child)})',
  SetOperation(:final operator, :final left, :final right) =>
    '(${_formula(left)} ${_symbol(operator)} ${_formula(right)})',
};

String _spoken(AppLocalizations copy, SetExpression expression) =>
    switch (expression) {
      SetReference(:final index) => _set(index),
      SetComplement(:final child) => copy.setTheoryComplementOf(
        _spoken(copy, child),
      ),
      SetOperation(:final operator, :final left, :final right) =>
        copy.setTheoryOperation(_spoken(copy, left), switch (operator) {
          SetOperator.union => copy.setTheoryUnion,
          SetOperator.intersection => copy.setTheoryIntersection,
          SetOperator.difference => copy.setTheoryDifference,
          SetOperator.symmetricDifference => copy.setTheorySymmetricDifference,
        }, _spoken(copy, right)),
    };

Iterable<SetOperator> _operations(SetExpression expression) sync* {
  switch (expression) {
    case SetReference():
      break;
    case SetComplement(:final child):
      yield SetOperator.difference;
      yield* _operations(child);
    case SetOperation(:final operator, :final left, :final right):
      yield operator;
      yield* _operations(left);
      yield* _operations(right);
  }
}

String _help(AppLocalizations copy, SetOperator operator) => switch (operator) {
  SetOperator.union => copy.setTheoryUnionHelp,
  SetOperator.intersection => copy.setTheoryIntersectionHelp,
  SetOperator.difference => copy.setTheoryDifferenceHelp,
  SetOperator.symmetricDifference => copy.setTheorySymmetricDifferenceHelp,
};
