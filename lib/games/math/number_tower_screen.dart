import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'number_tower_rules.dart';
import 'number_tower_session.dart';

class NumberTowerScreen extends StatelessWidget {
  const NumberTowerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberTowerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberTowerRun,
      NumberTowerSession,
      NumberTowerConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberTowerTitle,
      introduction: copy.numberTowerIntro,
      resultTitle: copy.numberTowerResult,
      resultSummary: (copy, run) => copy.numberTowerSummary(
        run.wins,
        run.roundCount,
        run.rightCells,
        run.scoredCells,
      ),
      tierDescription: (index) {
        final tier = NumberTowerTier.values[index];
        return copy.numberTowerScope(tier.rounds, tier.height, tier.holes);
      },
      practice: () => NumberTowerRun(NumberTowerDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeNumberTower,
        latest: store.latestNumberTower,
        start: (seed, tier) => store.startNumberTower(
          seed: seed,
          tier: NumberTowerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberTower(session, action, activeMs: elapsed),
        saveTime: store.saveNumberTowerTime,
        discard: store.discardNumberTower,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  NumberTowerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final filled = run.filled;
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(copy.numberTowerPrompt),
    const SizedBox(height: 5),
    Text(copy.numberTowerRule),
    const SizedBox(height: 10),
    _Tower(run: run, press: press),
    const SizedBox(height: 12),
    if (run.reviewing) ...[
      if (run.correct) Text(copy.numberTowerCorrect),
      for (var row = 0; row < panel.tier.height; row++)
        for (var column = 0; column <= row; column++)
          if (panel.holes.contains(towerCell(row, column)) &&
              run.picked(towerCell(row, column)) !=
                  panel.solution[towerCell(row, column)])
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                copy.numberTowerCorrection(
                  row + 1,
                  column + 1,
                  _number(run.picked(towerCell(row, column))!),
                  _number(panel.solution[towerCell(row, column)]),
                ),
              ),
            ),
    ] else ...[
      Text(copy.numberTowerProgress(filled.length, panel.holes.length)),
      const SizedBox(height: 7),
      Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          for (final (index, value) in panel.tiles.indexed)
            _TileOption(
              value: _number(value),
              label: copy.numberTowerTile(index + 1, _number(value)),
              placed: filled.containsValue(index),
              choose: press(NumberTowerRun.tileAction(index)),
            ),
        ],
      ),
      const SizedBox(height: 7),
      TextButton(
        onPressed: press(NumberTowerRun.clearAction),
        child: Text(copy.numberTowerClear),
      ),
      FilledButton(
        onPressed: press(NumberTowerRun.checkAction),
        child: Text(copy.numberTowerCheck),
      ),
    ],
  ];
}

class _Tower extends StatelessWidget {
  const _Tower({required this.run, required this.press});

  final NumberTowerRun run;
  final VoidCallback? Function(String) press;

  @override
  Widget build(BuildContext context) {
    final height = run.panel.tier.height;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = ((constraints.maxWidth - 4 * (height - 1)) / height)
            .clamp(0.0, 82.0);
        return Column(
          children: [
            for (var row = 0; row < height; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var column = 0; column <= row; column++) ...[
                      if (column > 0) const SizedBox(width: 4),
                      SizedBox(
                        width: width,
                        height: 50,
                        child: _TowerCell(
                          run: run,
                          row: row,
                          column: column,
                          choose: press(
                            NumberTowerRun.cellAction(towerCell(row, column)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TowerCell extends StatelessWidget {
  const _TowerCell({
    required this.run,
    required this.row,
    required this.column,
    required this.choose,
  });

  final NumberTowerRun run;
  final int row;
  final int column;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cell = towerCell(row, column);
    final expected = run.panel.solution[cell];
    final isHole = run.panel.holes.contains(cell);
    final value = isHole ? run.picked(cell) : expected;
    final label = copy.numberTowerCell(
      row + 1,
      column + 1,
      value == null ? copy.numberTowerBlank : _number(value),
    );
    final token = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        value == null ? '?' : _number(value),
        style: theme.textTheme.titleMedium,
      ),
    );
    if (!isHole) {
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: label,
        // Given numbers are carved blocks: a bevelled top edge and a darker
        // base, so the pyramid reads as a stacked tower.
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(colors.surfaceContainerHighest, Colors.white, .35)!,
                colors.surfaceContainerHighest,
                Color.lerp(colors.surfaceContainerHighest, colors.shadow, .12)!,
              ],
              stops: const [0, .55, 1],
            ),
            borderRadius: BorderRadius.circular(7),
            border: Border(
              bottom: BorderSide(
                color: colors.outline.withValues(alpha: .6),
                width: 3,
              ),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Center(child: token),
          ),
        ),
      );
    }
    final current = !run.reviewing && run.active == cell;
    final (background, foreground, outline) = switch ((
      run.reviewing,
      value == expected,
      current,
    )) {
      (true, false, _) => (
        colors.errorContainer,
        colors.onErrorContainer,
        colors.error,
      ),
      (true, true, _) || (_, _, true) => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        colors.primary,
      ),
      _ => (colors.surfaceContainerLowest, colors.onSurface, colors.outline),
    };
    return OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        minimumSize: Size.zero,
        padding: const EdgeInsets.all(4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(
          color: outline,
          width: current || run.reviewing ? 2 : 1,
        ),
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: foreground,
        disabledForegroundColor: foreground,
      ),
      child: Semantics(
        label: label,
        selected: current,
        excludeSemantics: true,
        child: token,
      ),
    );
  }
}

class _TileOption extends StatelessWidget {
  const _TileOption({
    required this.value,
    required this.label,
    required this.placed,
    required this.choose,
  });

  final String value;
  final String label;
  final bool placed;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(54, 48),
        backgroundColor: placed
            ? colors.secondaryContainer
            : colors.surfaceContainerLowest,
      ),
      onPressed: choose,
      child: Semantics(
        label: placed ? copy.numberTowerPlaced(label) : label,
        excludeSemantics: true,
        child: Text(value),
      ),
    );
  }
}

String _number(int value) => value < 0 ? '−${-value}' : '$value';
