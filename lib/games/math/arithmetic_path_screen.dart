import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'arithmetic_path_rules.dart';
import 'arithmetic_path_session.dart';
import 'exact_fraction.dart';

class ArithmeticPathScreen extends StatelessWidget {
  const ArithmeticPathScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ArithmeticPathStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ArithmeticPathRun,
      ArithmeticPathSession,
      ArithmeticPathConflict
    >(
      initialSeed: initialSeed,
      title: copy.arithmeticPathTitle,
      introduction: copy.arithmeticPathIntro,
      resultTitle: copy.arithmeticPathResult,
      resultSummary: (copy, run) =>
          copy.arithmeticPathSummary(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = ArithmeticPathTier.values[index];
        return copy.arithmeticPathScope(tier.rounds, tier.size, tier.moves);
      },
      practice: () => ArithmeticPathRun(ArithmeticPathDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeArithmeticPath,
        latest: store.latestArithmeticPath,
        start: (seed, tier) => store.startArithmeticPath(
          seed: seed,
          tier: ArithmeticPathTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveArithmeticPath(session, action, activeMs: elapsed),
        saveTime: store.saveArithmeticPathTime,
        discard: store.discardArithmeticPath,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ArithmeticPathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final value = _shown(run.value);
  final goal = _shown(run.panel.total);
  final cells = run.route;
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(copy.arithmeticPathTarget(goal)),
    const SizedBox(height: 6),
    Text(copy.arithmeticPathCurrent(value, run.moves, run.panel.tier.moves)),
    const SizedBox(height: 8),
    Table(
      children: [
        for (var row = 0; row < run.panel.tier.size; row++)
          TableRow(
            children: [
              for (var col = 0; col < run.panel.tier.size; col++)
                _PathTile(
                  run: run,
                  row: row,
                  column: col,
                  route: cells,
                  press: press(
                    ArithmeticPathRun.cellAction(
                      row * run.panel.tier.size + col,
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
    const SizedBox(height: 8),
    if (run.reviewing) ...[
      ChoiceHeading(
        run.correct
            ? copy.arithmeticPathHit
            : run.atGoal
            ? copy.arithmeticPathWrongTotal
            : copy.arithmeticPathWrongFinish,
      ),
      _RouteDetails(copy.arithmeticPathYourRoute, run.panel, cells),
      if (!run.correct)
        _RouteDetails(copy.arithmeticPathExample, run.panel, run.panel.witness),
    ] else ...[
      Text(copy.arithmeticPathRule),
      const SizedBox(height: 5),
      TextButton(
        onPressed: press(ArithmeticPathRun.undoAction),
        child: Text(copy.arithmeticPathUndo),
      ),
      FilledButton(
        onPressed: press(ArithmeticPathRun.checkAction),
        child: Text(copy.arithmeticPathCheck),
      ),
    ],
  ];
}

class _PathTile extends StatelessWidget {
  const _PathTile({
    required this.run,
    required this.row,
    required this.column,
    required this.route,
    required this.press,
  });
  final ArithmeticPathRun run;
  final int row;
  final int column;
  final List<int> route;
  final VoidCallback? press;

  @override
  Widget build(BuildContext context) {
    final panel = run.panel;
    final index = row * panel.tier.size + column;
    final calculation = panel.cells[index];
    final step = route.indexOf(index);
    final first = index == panel.start;
    final last = index == panel.goal;
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final label = first
        ? copy.arithmeticPathStartValue(panel.opening)
        : last
        ? copy.arithmeticPathFinishValue(
            calculation!.operation.symbol,
            calculation.amount,
          )
        : copy.arithmeticPathOperation(
            calculation!.operation.symbol,
            calculation.amount,
          );
    final positionLabel = copy.arithmeticPathCell(row + 1, column + 1, label);
    final description = step > 0
        ? copy.arithmeticPathVisited(positionLabel, step)
        : positionLabel;
    final (background, foreground, outline) = switch ((
      index == run.position,
      step >= 0,
      last,
      press != null,
    )) {
      (true, _, _, _) => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        colors.primary,
      ),
      (false, true, _, _) => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        colors.secondary,
      ),
      (false, false, true, _) => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        colors.tertiary,
      ),
      (false, false, false, true) => (
        colors.surfaceContainerLowest,
        colors.onSurface,
        colors.primary,
      ),
      _ => (
        colors.surfaceContainerHighest,
        colors.onSurface,
        colors.outlineVariant,
      ),
    };
    final theme = Theme.of(context).textTheme;
    final content = Semantics(
      label: description,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (first || last || step > 0)
              Text(
                first
                    ? copy.arithmeticPathStart
                    : last
                    ? copy.arithmeticPathFinish
                    : copy.arithmeticPathMove(step),
                style: theme.labelSmall?.copyWith(color: foreground),
              ),
            Text(
              first
                  ? '${panel.opening}'
                  : '${calculation!.operation.symbol}${calculation.amount}',
              style: theme.titleMedium?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(7),
    );
    return Padding(
      padding: const EdgeInsets.all(2),
      child: SizedBox(
        height: 53,
        child: OutlinedButton(
          onPressed: press,
          style: OutlinedButton.styleFrom(
            shape: shape,
            padding: const EdgeInsets.all(3),
            minimumSize: Size.zero,
            backgroundColor: background,
            disabledBackgroundColor: background,
            foregroundColor: foreground,
            disabledForegroundColor: foreground,
            side: BorderSide(
              color: outline,
              width: index == run.position ? 2 : 1,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

class _RouteDetails extends StatelessWidget {
  const _RouteDetails(this.title, this.panel, this.route);
  final String title;
  final ArithmeticPathPanel panel;
  final List<int> route;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    var current = ExactFraction(panel.opening);
    final steps = <Widget>[];
    for (final (index, cell) in route.skip(1).indexed) {
      final calculation = panel.cells[cell]!;
      final next = calculation.apply(current);
      steps.add(
        Text(
          copy.arithmeticPathWorked(
            index + 1,
            cell ~/ panel.tier.size + 1,
            cell % panel.tier.size + 1,
            _shown(current),
            calculation.operation.symbol,
            calculation.amount,
            _shown(next),
          ),
        ),
      );
      current = next;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 5),
            ...steps,
          ],
        ),
      ),
    );
  }
}

String _shown(ExactFraction value) => value.toString().replaceFirst('-', '−');
