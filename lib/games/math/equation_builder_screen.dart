import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'equation_builder_rules.dart';
import 'equation_builder_session.dart';

class EquationBuilderScreen extends StatelessWidget {
  const EquationBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final EquationBuilderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      EquationBuilderRun,
      EquationBuilderSession,
      EquationBuilderConflict
    >(
      initialSeed: initialSeed,
      title: copy.equationBuilderTitle,
      introduction: copy.equationBuilderIntro,
      resultTitle: copy.equationBuilderResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = EquationBuilderTier.values[index];
        return copy.equationBuilderScope(
          tier.rounds,
          tier.leftTerms + tier.rightTerms,
        );
      },
      practice: () => EquationBuilderRun(EquationBuilderDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeEquationBuilder,
        latest: store.latestEquationBuilder,
        start: (seed, tier) => store.startEquationBuilder(
          seed: seed,
          tier: EquationBuilderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveEquationBuilder(session, action, activeMs: elapsed),
        saveTime: store.saveEquationBuilderTime,
        discard: store.discardEquationBuilder,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  EquationBuilderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final layout = run.slots;
  final puzzle = run.puzzle;
  VoidCallback? choose(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(copy.equationBuilderPrompt),
    const SizedBox(height: 8),
    _Side(
      label: copy.equationBuilderLeft,
      from: 0,
      to: puzzle.leftLength,
      run: run,
      layout: layout,
      choose: choose,
    ),
    Semantics(
      label: copy.equationBuilderEquals,
      excludeSemantics: true,
      child: Center(
        child: Text('=', style: Theme.of(context).textTheme.titleLarge),
      ),
    ),
    _Side(
      label: copy.equationBuilderRight,
      from: puzzle.leftLength,
      to: layout.length,
      run: run,
      layout: layout,
      choose: choose,
    ),
    const SizedBox(height: 12),
    if (run.reviewing)
      _Review(run: run)
    else ...[
      Text(
        puzzle.needsNumber(run.active)
            ? copy.equationBuilderChooseNumber
            : copy.equationBuilderChooseOperator,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          for (final (index, token) in puzzle.tiles.indexed)
            _Tile(
              label: layout.contains(index)
                  ? copy.equationBuilderPlaced(_tileLabel(copy, index, token))
                  : _tileLabel(copy, index, token),
              text: _symbol(token),
              onPressed: choose(EquationBuilderRun.tileAction(index)),
              highlighted: layout.contains(index),
              selected: false,
              large: false,
            ),
        ],
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: choose(EquationBuilderRun.clearAction),
        child: Text(copy.equationBuilderClear),
      ),
      FilledButton(
        onPressed: choose(EquationBuilderRun.checkAction),
        child: Text(copy.equationBuilderCheck),
      ),
    ],
  ];
}

class _Side extends StatelessWidget {
  const _Side({
    required this.label,
    required this.from,
    required this.to,
    required this.run,
    required this.layout,
    required this.choose,
  });

  final String label;
  final int from;
  final int to;
  final EquationBuilderRun run;
  final List<int?> layout;
  final VoidCallback? Function(String) choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var index = from; index < to; index++) ...[
              if (index != from) const SizedBox(width: 4),
              Expanded(child: _slot(copy, index)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _slot(AppLocalizations copy, int index) {
    final choice = layout[index];
    final token = choice == null ? null : run.puzzle.tiles[choice];
    final expected = run.puzzle.needsNumber(index)
        ? copy.equationBuilderNumber
        : copy.equationBuilderOperator;
    final name = copy.equationBuilderSlot(
      index + 1,
      expected,
      token == null ? copy.equationBuilderEmpty : _value(copy, token),
    );
    return _Tile(
      label: name,
      text: token == null
          ? (run.puzzle.needsNumber(index) ? '?' : '·')
          : _symbol(token),
      onPressed: choose(EquationBuilderRun.slotAction(index)),
      highlighted: token != null,
      selected: !run.reviewing && run.active == index,
      large: true,
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.text,
    required this.onPressed,
    required this.highlighted,
    required this.selected,
    required this.large,
  });

  final String label;
  final String text;
  final VoidCallback? onPressed;
  final bool highlighted;
  final bool selected;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final background = selected
        ? colors.primaryContainer
        : highlighted
        ? colors.secondaryContainer
        : colors.surfaceContainerLowest;
    final foreground = selected
        ? colors.onPrimaryContainer
        : highlighted
        ? colors.onSecondaryContainer
        : colors.onSurface;
    final border = selected ? colors.primary : colors.outline;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(large ? 0 : 53, 48),
          padding: const EdgeInsets.all(5),
          foregroundColor: foreground,
          disabledForegroundColor:
              onPressed == null && !selected && !highlighted
              ? colors.onSurfaceVariant
              : foreground,
          backgroundColor: background,
          disabledBackgroundColor: background,
          side: BorderSide(color: border, width: selected ? 2 : 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Semantics(
          label: label,
          selected: selected,
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, style: theme.textTheme.titleMedium),
          ),
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.run});

  final EquationBuilderRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final left = run.leftValue;
    final right = run.rightValue;
    final example = puzzle.example
        .map((index) => _symbol(puzzle.tiles[index]))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          left == null || right == null
              ? copy.equationBuilderInvalid
              : copy.equationBuilderValues('$left', '$right'),
        ),
        if (!run.correct) ...[
          const SizedBox(height: 7),
          Text(
            copy.equationBuilderExample(
              example.take(puzzle.leftLength).join(' '),
              example.skip(puzzle.leftLength).join(' '),
            ),
          ),
        ],
      ],
    );
  }
}

String _tileLabel(AppLocalizations copy, int index, EquationToken token) =>
    copy.equationBuilderTile(index + 1, _value(copy, token));

String _symbol(EquationToken token) =>
    token.number?.toString() ?? token.operator!.symbol;

String _value(AppLocalizations copy, EquationToken token) =>
    switch (token.operator) {
      EquationOperator.add => copy.equationBuilderAdd,
      EquationOperator.subtract => copy.equationBuilderSubtract,
      EquationOperator.multiply => copy.equationBuilderMultiply,
      EquationOperator.divide => copy.equationBuilderDivide,
      null => token.number!.toString(),
    };
