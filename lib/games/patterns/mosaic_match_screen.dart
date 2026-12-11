import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'mosaic_match_rules.dart';
import 'mosaic_match_session.dart';

class MosaicMatchScreen extends StatelessWidget {
  const MosaicMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MosaicMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MosaicMatchRun,
      MosaicMatchSession,
      MosaicMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.mosaicMatchTitle,
      introduction: copy.mosaicMatchIntro,
      resultTitle: copy.mosaicMatchResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MosaicMatchTier.values[index];
        return tier.mirror
            ? copy.mosaicMatchScopeMirror(tier.rounds, tier.size)
            : copy.mosaicMatchScope(tier.rounds, tier.size);
      },
      practice: () => MosaicMatchRun(MosaicMatchDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _MosaicBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeMosaicMatch,
        latest: store.latestMosaicMatch,
        start: (seed, tier) => store.startMosaicMatch(
          seed: seed,
          tier: MosaicMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMosaicMatch(session, action, activeMs: elapsed),
        saveTime: store.saveMosaicMatchTime,
        discard: store.discardMosaicMatch,
      ),
    );
  }
}

String cornerName(AppLocalizations copy, Tile tile) => switch (tile) {
  0 => copy.mosaicMatchTopLeft,
  1 => copy.mosaicMatchTopRight,
  2 => copy.mosaicMatchBottomRight,
  _ => copy.mosaicMatchBottomLeft,
};

String mapText(AppLocalizations copy, List<Tile> tiles, int size) => [
  for (var r = 0; r < size; r++)
    copy.patternCompletionRowText(
      r + 1,
      [
        for (var c = 0; c < size; c++) cornerName(copy, tiles[r * size + c]),
      ].join(', '),
    ),
].join('; ');

class _MosaicBoard extends StatelessWidget {
  const _MosaicBoard(this.run, this.submit);

  final MosaicMatchRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final n = puzzle.size;
    final wrong = run.reviewing ? run.mismatches.toSet() : <int>{};
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? (puzzle.mirror
                    ? copy.mosaicMatchPromptMirror
                    : copy.mosaicMatchPrompt)
              : run.correct
              ? copy.mosaicMatchCorrect
              : copy.mosaicMatchIncorrect,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            Semantics(
              container: true,
              label: copy.mosaicMatchTarget(mapText(copy, puzzle.target, n)),
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(copy.mosaicMatchTargetTitle),
                  const SizedBox(height: 4),
                  _Mosaic(
                    tiles: puzzle.target,
                    size: n,
                    cell: 30,
                    colors: colors,
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Text(copy.mosaicMatchBuildTitle),
                const SizedBox(height: 4),
                Column(
                  children: [
                    for (var r = 0; r < n; r++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var c = 0; c < n; c++)
                            _TileButton(
                              tile: run.tiles[r * n + c],
                              wrong: wrong.contains(r * n + c),
                              label: copy.mosaicMatchCell(
                                r + 1,
                                c + 1,
                                cornerName(copy, run.tiles[r * n + c]),
                              ),
                              onPressed: run.reviewing
                                  ? null
                                  : perform(
                                      MosaicMatchRun.turnAction(r * n + c),
                                    ),
                              colors: colors,
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (run.reviewing && !run.correct)
          Text(copy.mosaicMatchReview(wrong.length))
        else if (!run.reviewing) ...[
          Text(copy.mosaicMatchHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(MosaicMatchRun.clearAction),
              child: Text(copy.mosaicMatchClear),
            ),
          ),
          FilledButton(
            onPressed: perform(MosaicMatchRun.checkAction),
            child: Text(copy.mosaicMatchCheck),
          ),
        ],
      ],
    );
  }
}

class _TileButton extends StatelessWidget {
  const _TileButton({
    required this.tile,
    required this.wrong,
    required this.label,
    required this.onPressed,
    required this.colors,
  });

  final Tile tile;
  final bool wrong;
  final String label;
  final VoidCallback? onPressed;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(2),
    child: SizedBox.square(
      dimension: 48,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          side: BorderSide(
            color: wrong ? colors.error : colors.outline,
            width: wrong ? 3 : 1,
          ),
        ),
        onPressed: onPressed,
        child: Semantics(
          excludeSemantics: true,
          label: label,
          child: CustomPaint(
            size: const Size.square(40),
            painter: _TilePainter(tile, colors),
          ),
        ),
      ),
    ),
  );
}

class _Mosaic extends StatelessWidget {
  const _Mosaic({
    required this.tiles,
    required this.size,
    required this.cell,
    required this.colors,
  });

  final List<Tile> tiles;
  final int size;
  final double cell;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var r = 0; r < size; r++)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var c = 0; c < size; c++)
              Container(
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: CustomPaint(
                  size: Size.square(cell),
                  painter: _TilePainter(tiles[r * size + c], colors),
                ),
              ),
          ],
        ),
    ],
  );
}

class _TilePainter extends CustomPainter {
  _TilePainter(this.tile, this.colors);

  final Tile tile;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLow,
    );
    final corners = [Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)];
    final path = Path()
      ..addPolygon([
        corners[(tile + 3) % 4],
        corners[tile],
        corners[(tile + 1) % 4],
      ], true);
    canvas.drawPath(path, Paint()..color = colors.primary);
  }

  @override
  bool shouldRepaint(_TilePainter oldDelegate) =>
      oldDelegate.tile != tile || oldDelegate.colors != colors;
}
