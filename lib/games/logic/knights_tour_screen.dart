import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'knights_tour_rules.dart';
import 'knights_tour_session.dart';

class KnightsTourScreen extends StatelessWidget {
  const KnightsTourScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final KnightsTourStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      KnightsTourRun,
      KnightsTourSession,
      KnightsTourConflict
    >(
      initialSeed: initialSeed,
      title: copy.knightsTourTitle,
      introduction: copy.knightsTourIntro,
      resultTitle: copy.knightsTourResult,
      resultSummary: (copy, run) => copy.knightsTourCompleted(run.roundCount),
      tierDescription: (index) {
        final tier = KnightsTourTier.values[index];
        return copy.knightsTourScope(
          tier.rounds,
          tier.columns,
          tier.rows,
          tier.openCells,
        );
      },
      practice: () => KnightsTourRun(KnightsTourDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeKnightsTour,
        latest: store.latestKnightsTour,
        start: (seed, tier) => store.startKnightsTour(
          seed: seed,
          tier: KnightsTourTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveKnightsTour(session, action, activeMs: elapsed),
        saveTime: store.saveKnightsTourTime,
        discard: store.discardKnightsTour,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  KnightsTourRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final tier = puzzle.tier;
  final path = run.path;
  final legalCount = puzzle.open.where(run.canVisit).length;
  return [
    ChoiceHeading(copy.knightsTourBoard),
    const SizedBox(height: 6),
    Text(copy.knightsTourVisited(path.length, puzzle.open.length)),
    const SizedBox(height: 4),
    Text(copy.knightsTourEffort(run.effort, puzzle.open.length - 1)),
    const SizedBox(height: 9),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 396),
        child: AspectRatio(
          aspectRatio: tier.columns / tier.rows,
          child: Column(
            children: [
              for (var row = 0; row < tier.rows; row++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var column = 0; column < tier.columns; column++)
                        Expanded(
                          child: _Square(
                            cell: row * tier.columns + column,
                            run: run,
                            path: path,
                            activate: act,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    const SizedBox(height: 11),
    if (run.reviewing)
      ChoiceHeading(copy.knightsTourCleared(run.roundPoints))
    else ...[
      if (legalCount == 0)
        Semantics(
          liveRegion: true,
          child: Text(
            copy.knightsTourDeadEnd,
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
          ),
        )
      else
        Text(copy.knightsTourLegend),
      const SizedBox(height: 6),
      OutlinedButton(
        onPressed: act == null || !run.canApply(KnightsTourRun.undoAction)
            ? null
            : () => act(KnightsTourRun.undoAction),
        child: Text(copy.knightsTourUndo),
      ),
    ],
  ];
}

class _Square extends StatelessWidget {
  const _Square({
    required this.cell,
    required this.run,
    required this.path,
    required this.activate,
  });

  final int cell;
  final KnightsTourRun run;
  final List<int> path;
  final ValueChanged<String>? activate;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final puzzle = run.puzzle;
    final row = cell ~/ puzzle.tier.columns;
    final column = cell % puzzle.tier.columns;
    final current = cell == run.current;
    final blocked = !puzzle.open.contains(cell);
    final visited = path.indexOf(cell) + 1;
    final legal = run.canVisit(cell);
    final status = current
        ? copy.knightsTourHere(visited)
        : blocked
        ? copy.knightsTourBlocked
        : visited > 0
        ? copy.knightsTourTrail(visited)
        : legal
        ? copy.knightsTourLegal
        : copy.knightsTourOpen;
    final location = '${String.fromCharCode(65 + column)}${row + 1}';
    final fill = current
        ? colors.primary
        : blocked
        ? colors.surfaceContainerHighest
        : legal
        ? colors.tertiaryContainer
        : visited > 0
        ? colors.secondaryContainer
        : (row + column).isEven
        ? colors.surfaceContainerLow
        : colors.surfaceContainer;
    final foreground = current
        ? colors.onPrimary
        : visited > 0
        ? colors.onSecondaryContainer
        : colors.onSurfaceVariant;
    final cellLabel = copy.knightsTourSquare(location, status);
    final symbol = ExcludeSemantics(
      child: current
          ? CustomPaint(
              size: const Size.square(25),
              painter: _Knight(foreground),
            )
          : blocked
          ? Icon(CandyIcons.cross, size: 15, color: foreground)
          : visited > 0
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$visited',
                style: theme.textTheme.labelLarge?.copyWith(color: foreground),
              ),
            )
          : legal
          ? Icon(Icons.circle, size: 12, color: colors.onTertiaryContainer)
          : const SizedBox.shrink(),
    );
    final label = Semantics(
      label: cellLabel,
      child: Padding(padding: const EdgeInsets.all(4), child: symbol),
    );
    return Padding(
      padding: const EdgeInsets.all(1.2),
      child: DecoratedBox(
        key: ValueKey(location),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: legal && activate != null
            ? TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                ),
                onPressed: () => activate!(KnightsTourRun.visit(cell)),
                child: label,
              )
            : Semantics(
                container: true,
                label: cellLabel,
                child: Center(child: symbol),
              ),
      ),
    );
  }
}

class _Knight extends CustomPainter {
  const _Knight(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 26, size.height / 26);
    final outline = Path()
      ..moveTo(6, 23)
      ..lineTo(21, 23)
      ..lineTo(20, 20)
      ..quadraticBezierTo(22, 14, 19, 9)
      ..lineTo(17, 5)
      ..lineTo(16, 2)
      ..lineTo(12, 5)
      ..lineTo(9, 4)
      ..lineTo(8, 8)
      ..lineTo(3, 13)
      ..lineTo(5, 16)
      ..lineTo(10, 15)
      ..quadraticBezierTo(8, 19, 6, 23)
      ..close();
    canvas.drawPath(outline, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Knight oldDelegate) =>
      oldDelegate.color != color;
}
