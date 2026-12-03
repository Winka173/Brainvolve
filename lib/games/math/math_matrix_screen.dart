import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'buffered_number_input.dart';
import 'math_matrix_rules.dart';
import 'math_matrix_session.dart';

class MathMatrixScreen extends StatelessWidget {
  const MathMatrixScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MathMatrixStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MathMatrixRun,
      MathMatrixSession,
      MathMatrixConflict
    >(
      initialSeed: initialSeed,
      title: copy.mathMatrixTitle,
      introduction: copy.mathMatrixIntro,
      resultTitle: copy.mathMatrixResult,
      resultSummary: (copy, run) => copy.mathMatrixSummary(
        run.wins,
        run.roundCount,
        run.rightCells,
        run.scoredCells,
      ),
      tierDescription: (index) {
        final tier = MathMatrixTier.values[index];
        return copy.mathMatrixScope(tier.rounds, tier.size, tier.holes);
      },
      practice: () => MathMatrixRun(MathMatrixDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeMathMatrix,
        latest: store.latestMathMatrix,
        start: (seed, tier) => store.startMathMatrix(
          seed: seed,
          tier: MathMatrixTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMathMatrix(session, action, activeMs: elapsed),
        saveTime: store.saveMathMatrixTime,
        discard: store.discardMathMatrix,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MathMatrixRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  return [
    ChoiceHeading(copy.mathMatrixPrompt),
    const SizedBox(height: 5),
    Text(copy.mathMatrixRule),
    const SizedBox(height: 8),
    if (run.reviewing) ...[
      _Grid(run: run),
      const SizedBox(height: 8),
      if (run.correct)
        Text(copy.mathMatrixCorrect)
      else
        for (final cell in panel.holes)
          if (run.entered(cell) != panel.solution[cell])
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                copy.mathMatrixCorrection(
                  cell ~/ panel.size + 1,
                  cell % panel.size + 1,
                  _number(run.entered(cell)!),
                  _number(panel.solution[cell]),
                ),
              ),
            ),
    ] else
      BufferedNumberInput(
        run: run,
        send: act,
        builder: (context, queue) {
          VoidCallback? press(String action) =>
              act != null && run.canApply(action) ? () => queue(action) : null;
          final check = press(MathMatrixRun.checkAction);
          return CallbackShortcuts(
            bindings: {
              ...digitBindings(queue),
              if (panel.tier.diagonals) ...{
                const SingleActivator(LogicalKeyboardKey.minus): () =>
                    queue(MathMatrixRun.signAction),
                const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
                    queue(MathMatrixRun.signAction),
              },
              const SingleActivator(LogicalKeyboardKey.backspace): () =>
                  queue(MathMatrixRun.eraseAction),
              const SingleActivator(LogicalKeyboardKey.delete): () =>
                  queue(MathMatrixRun.clearAction),
              const SingleActivator(LogicalKeyboardKey.enter): ?check,
              const SingleActivator(LogicalKeyboardKey.numpadEnter): ?check,
            },
            child: Focus(
              autofocus: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Builder(
                    builder: (gridContext) => _Grid(
                      run: run,
                      choose: (cell) {
                        if (act == null || !panel.holes.contains(cell)) {
                          return null;
                        }
                        return () {
                          Focus.of(gridContext).requestFocus();
                          if (cell != run.active) {
                            queue(MathMatrixRun.cellAction(cell));
                          }
                        };
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      copy.mathMatrixDraft(
                        run.active ~/ panel.size + 1,
                        run.active % panel.size + 1,
                        run.draft.isEmpty
                            ? copy.mathMatrixBlank
                            : run.draft.replaceFirst('-', '−'),
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (var digit = 0; digit < 10; digit++)
                        _Key(label: '$digit', onPressed: press('$digit')),
                      if (panel.tier.diagonals)
                        _Key(
                          label: '±',
                          accessibleName: copy.missingNumberToggleSign,
                          onPressed: press(MathMatrixRun.signAction),
                        ),
                      OutlinedButton(
                        onPressed: press(MathMatrixRun.eraseAction),
                        child: Semantics(
                          label: copy.missingNumberDelete,
                          excludeSemantics: true,
                          child: const Icon(Icons.backspace_outlined),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(copy.mathMatrixProgress(run.filled, panel.holes.length)),
                  const SizedBox(height: 5),
                  FilledButton(
                    onPressed: check,
                    child: Text(copy.mathMatrixCheck),
                  ),
                ],
              ),
            ),
          );
        },
      ),
  ];
}

class _Grid extends StatelessWidget {
  const _Grid({required this.run, this.choose});

  final MathMatrixRun run;
  final VoidCallback? Function(int)? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final panel = run.panel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Table(
          children: [
            TableRow(
              children: [
                for (var column = 0; column < panel.size; column++)
                  _Total(
                    value: panel.columnTotal(column),
                    description: copy.mathMatrixColumnSum(
                      column + 1,
                      _number(panel.columnTotal(column)),
                    ),
                  ),
                const SizedBox.shrink(),
              ],
            ),
            for (var row = 0; row < panel.size; row++)
              TableRow(
                children: [
                  for (var column = 0; column < panel.size; column++)
                    _Cell(
                      run: run,
                      row: row,
                      column: column,
                      onPressed: choose?.call(row * panel.size + column),
                    ),
                  _Total(
                    value: panel.rowTotal(row),
                    description: copy.mathMatrixRowSum(
                      row + 1,
                      _number(panel.rowTotal(row)),
                    ),
                  ),
                ],
              ),
          ],
        ),
        if (panel.tier.diagonals) ...[
          const SizedBox(height: 6),
          Text(
            copy.mathMatrixDiagonals(
              _number(panel.diagonalTotal(falling: true)),
              _number(panel.diagonalTotal(falling: false)),
            ),
          ),
        ],
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.value, required this.description});
  final int value;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Semantics(
          label: description,
          container: true,
          excludeSemantics: true,
          child: SizedBox(
            height: 45,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _number(value),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.run,
    required this.row,
    required this.column,
    required this.onPressed,
  });

  final MathMatrixRun run;
  final int row;
  final int column;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final panel = run.panel;
    final index = row * panel.size + column;
    final editable = panel.holes.contains(index);
    final target = panel.solution[index];
    final value = editable ? run.entered(index) : target;
    final selected = editable && !run.reviewing && run.active == index;
    final (background, foreground) = switch ((
      editable,
      run.reviewing,
      value == target,
      selected,
    )) {
      (true, true, false, _) => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      (true, true, true, _) ||
      (_, _, _, true) => (colors.primaryContainer, colors.onPrimaryContainer),
      (true, _, _, _) => (colors.surfaceContainerLowest, colors.onSurface),
      _ => (colors.surfaceContainerHighest, colors.onSurface),
    };
    final label = copy.mathMatrixCell(
      row + 1,
      column + 1,
      value == null ? copy.mathMatrixBlank : _number(value),
    );
    final token = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        value == null ? '?' : _number(value),
        style: theme.textTheme.titleMedium?.copyWith(color: foreground),
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(7),
    );
    return Padding(
      padding: const EdgeInsets.all(2),
      child: SizedBox(
        height: 45,
        child: editable && !run.reviewing
            ? OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  shape: shape,
                  padding: const EdgeInsets.all(4),
                  minimumSize: Size.zero,
                  backgroundColor: background,
                  disabledBackgroundColor: background,
                  side: BorderSide(
                    color: selected ? colors.primary : colors.outline,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Semantics(
                  label: label,
                  selected: selected,
                  excludeSemantics: true,
                  child: token,
                ),
              )
            : Semantics(
                label: label,
                container: true,
                excludeSemantics: true,
                child: Material(
                  color: background,
                  shape: shape,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: token,
                  ),
                ),
              ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.onPressed,
    this.accessibleName,
  });
  final String label;
  final String? accessibleName;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(47, 46),
      padding: const EdgeInsets.all(6),
    ),
    child: accessibleName == null
        ? Text(label)
        : Semantics(
            label: accessibleName,
            excludeSemantics: true,
            child: Text(label),
          ),
  );
}

String _number(int value) => '$value'.replaceFirst('-', '−');
