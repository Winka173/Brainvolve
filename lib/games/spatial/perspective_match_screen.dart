import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'cube_structure_painter.dart';
import 'perspective_match_rules.dart';
import 'perspective_match_session.dart';

class PerspectiveMatchScreen extends StatelessWidget {
  const PerspectiveMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PerspectiveMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PerspectiveMatchRun,
      PerspectiveMatchSession,
      PerspectiveMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.perspectiveMatchTitle,
      introduction: copy.perspectiveMatchIntro,
      resultTitle: copy.perspectiveMatchResult,
      resultSummary: (copy, run) =>
          copy.perspectiveMatchSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PerspectiveMatchTier.values[index];
        return copy.perspectiveMatchScope(
          tier.rounds,
          tier.views,
          tier.choices,
        );
      },
      practice: () => PerspectiveMatchRun(PerspectiveMatchDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _board(context, run, submit),
          ),
        ),
      ],
      actions: (
        active: store.activePerspectiveMatch,
        latest: store.latestPerspectiveMatch,
        start: (seed, tier) => store.startPerspectiveMatch(
          seed: seed,
          tier: PerspectiveMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePerspectiveMatch(session, action, activeMs: elapsed),
        saveTime: store.savePerspectiveMatchTime,
        discard: store.discardPerspectiveMatch,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  PerspectiveMatchRun run,
  ValueChanged<String> act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  final object = puzzle.object;
  final view = switch (puzzle.view) {
    ProjectionView.front => copy.perspectiveMatchFront,
    ProjectionView.right => copy.perspectiveMatchRight,
    ProjectionView.top => copy.perspectiveMatchTop,
    ProjectionView.back => copy.perspectiveMatchBack,
    ProjectionView.left => copy.perspectiveMatchLeft,
  };
  VoidCallback? press(String action) =>
      run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(copy.perspectiveMatchPrompt(view)),
    const SizedBox(height: 8),
    if (run.heights)
      _HeightDiagram(run)
    else ...[
      DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Semantics(
          image: true,
          label: copy.perspectiveMatchModel(object.side, run.turn * 90),
          excludeSemantics: true,
          child: SizedBox(
            height: 215,
            child: CustomPaint(
              painter: CubeStructurePainter(
                object,
                run.turn,
                colors,
                showOrientation: true,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(copy.perspectiveMatchOrientationLegend),
      Text(copy.perspectiveMatchCamera(run.turn * 90)),
    ],
    if (!run.reviewing) ...[
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          if (!run.heights)
            OutlinedButton(
              onPressed: press(PerspectiveMatchRun.rotateAction),
              child: Text(copy.perspectiveMatchRotate),
            ),
          OutlinedButton(
            onPressed: press(PerspectiveMatchRun.inspectAction),
            child: Text(
              run.heights
                  ? copy.perspectiveMatchViewModel
                  : copy.perspectiveMatchInspect,
            ),
          ),
        ],
      ),
    ],
    const SizedBox(height: 10),
    LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth >= 470 ? 3 : 2;
        final width = (limits.maxWidth - 7 * (columns - 1)) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final (index, choice) in puzzle.options.indexed)
              SizedBox(
                width: width,
                child: _ProjectionOption(
                  projection: choice,
                  index: index,
                  success: run.reviewing && index == puzzle.answerIndex,
                  error:
                      run.reviewing &&
                      index == run.selected &&
                      index != puzzle.answerIndex,
                  onPressed: press('$index'),
                ),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 8),
      Text(
        puzzle.view == ProjectionView.top
            ? copy.perspectiveMatchTopRule
            : copy.perspectiveMatchSideRule,
      ),
    ],
  ];
}

class _HeightDiagram extends StatelessWidget {
  const _HeightDiagram(this.run);
  final PerspectiveMatchRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final object = run.puzzle.object;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.perspectiveMatchOriginalHeights),
        const SizedBox(height: 5),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 286),
            child: Table(
              children: [
                for (var row = 0; row < object.side; row++)
                  TableRow(
                    children: [
                      for (var column = 0; column < object.side; column++)
                        Padding(
                          padding: const EdgeInsets.all(2),
                          child: Semantics(
                            container: true,
                            label: copy.perspectiveMatchHeight(
                              row + 1,
                              column + 1,
                              object.heights[row * object.side + column],
                            ),
                            excludeSemantics: true,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color:
                                    object.heights[row * object.side + column] >
                                        0
                                    ? colors.secondaryContainer
                                    : colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: SizedBox(
                                height: 42,
                                child: Center(
                                  child: Text(
                                    '${object.heights[row * object.side + column]}',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProjectionOption extends StatelessWidget {
  const _ProjectionOption({
    required this.projection,
    required this.index,
    required this.success,
    required this.error,
    required this.onPressed,
  });
  final PerspectiveProjection projection;
  final int index;
  final bool success;
  final bool error;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final label = success
        ? copy.perspectiveMatchCorrect(index + 1)
        : error
        ? copy.perspectiveMatchPicked(index + 1)
        : copy.perspectiveMatchChoice(index + 1);
    final (background, ink) = success
        ? (colors.primaryContainer, colors.onPrimaryContainer)
        : error
        ? (colors.errorContainer, colors.onErrorContainer)
        : (colors.surfaceContainerLowest, colors.onSurface);
    final squares = projection.visible
        .map(
          (cell) => copy.perspectiveMatchCell(
            cell ~/ projection.size + 1,
            cell % projection.size + 1,
          ),
        )
        .join(' · ');
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: ink,
        disabledForegroundColor: ink,
        side: BorderSide(
          color: success
              ? colors.primary
              : error
              ? colors.error
              : colors.outlineVariant,
        ),
      ),
      child: Semantics(
        label: '$label · $squares',
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, textAlign: TextAlign.center),
            const SizedBox(height: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 91),
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _ProjectionPainter(
                    projection,
                    ink,
                    colors.outlineVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectionPainter extends CustomPainter {
  const _ProjectionPainter(this.projection, this.filled, this.line);
  final PerspectiveProjection projection;
  final Color filled;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / projection.size;
    final ink = Paint()..color = filled;
    final border = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (final cell in projection.visible) {
      final startX = (cell % projection.size) * unit;
      final startY = (cell ~/ projection.size) * unit;
      canvas.drawRect(
        Rect.fromLTWH(startX + 1, startY + 1, unit - 2, unit - 2),
        ink,
      );
    }
    for (var index = 0; index <= projection.size; index++) {
      final offset = index * unit;
      canvas.drawLine(Offset(offset, 0), Offset(offset, size.height), border);
      canvas.drawLine(Offset(0, offset), Offset(size.width, offset), border);
    }
  }

  @override
  bool shouldRepaint(_ProjectionPainter oldDelegate) =>
      oldDelegate.projection.signature != projection.signature ||
      oldDelegate.projection.size != projection.size ||
      oldDelegate.filled != filled ||
      oldDelegate.line != line;
}
