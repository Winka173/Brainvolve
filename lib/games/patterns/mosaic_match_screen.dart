import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  MosaicMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final n = puzzle.size;
  final wrong = run.reviewing ? run.mismatches.toSet() : const <int>{};
  final asks = [
    PlayAsk(
      puzzle.mirror ? copy.mosaicMatchPromptMirror : copy.mosaicMatchPrompt,
    ),
    PlayAsk(copy.mosaicMatchCorrect),
    PlayAsk(
      copy.mosaicMatchIncorrect,
      note: copy.mosaicMatchReview(wrong.length),
    ),
  ];
  final face = PlayTheme.of(context).face(run.round);
  VoidCallback? press(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);
  PlayCell tile(Tile tile, Color face) => PlayCell(
    face: face,
    value: tile,
    content: (ink) =>
        CustomPaint(size: Size.infinite, painter: _CornerPainter(tile, ink)),
  );
  return PlayRound(
    ask:
        asks[!run.reviewing
            ? 0
            : run.correct
            ? 1
            : 2],
    asks: asks,
    minBoard: 400,
    hold: 1500,
    action: FilledButton(
      onPressed: press(MosaicMatchRun.checkAction),
      child: Text(copy.mosaicMatchCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: press(MosaicMatchRun.clearAction),
        child: Text(copy.mosaicMatchClear),
      ),
    ),
    board: LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight;
        Widget part(String name, Widget cells) => Column(
          children: [
            Text(name, style: playText(context, 15)),
            const SizedBox(height: 4),
            Expanded(child: cells),
          ],
        );
        final target = part(
          copy.mosaicMatchTargetTitle,
          Semantics(
            container: true,
            label: copy.mosaicMatchTarget(mapText(copy, puzzle.target, n)),
            excludeSemantics: true,
            child: ExcludeFocus(
              child: PlayCells(
                rows: n,
                columns: n,
                most: 60,
                label: (_) => '',
                onTap: null,
                cell: (i) => tile(puzzle.target[i], PlayTone.plain),
              ),
            ),
          ),
        );
        final mine = part(
          copy.mosaicMatchBuildTitle,
          BufferedRoundInput(
            key: ValueKey(run.round),
            run: run,
            send: act,
            builder: (context, submit) => PlayCells(
              rows: n,
              columns: n,
              most: 92,
              solved: run.correct,
              verdict: run.reviewing && !run.correct
                  ? (i) => wrong.contains(i) ? false : null
                  : null,
              label: (i) => copy.mosaicMatchCell(
                i ~/ n + 1,
                i % n + 1,
                cornerName(copy, run.tiles[i]),
              ),
              onTap: run.reviewing
                  ? null
                  : (i) => submit(MosaicMatchRun.turnAction(i)),
              cell: (i) => tile(run.tiles[i], face),
            ),
          ),
        );
        return Column(
          children: [
            Expanded(
              child: Flex(
                direction: wide ? Axis.horizontal : Axis.vertical,
                spacing: 8,
                children: [
                  Expanded(flex: 4, child: target),
                  Expanded(flex: wide ? 5 : 7, child: mine),
                ],
              ),
            ),
            BoardNote(
              run.reviewing
                  ? null
                  : run.exhausted
                  ? copy.spatialGridLimit
                  : copy.mosaicMatchHelp,
            ),
          ],
        );
      },
    ),
  );
}

/// Half of the piece filled towards one corner.
class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.tile, this.ink);

  final Tile tile;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(size.shortestSide * .16);
    final corners = [
      box.topLeft,
      box.topRight,
      box.bottomRight,
      box.bottomLeft,
    ];
    final path = Path()
      ..addPolygon([
        corners[(tile + 3) % 4],
        corners[tile],
        corners[(tile + 1) % 4],
      ], true);
    canvas
      ..drawPath(path, Paint()..color = ink)
      ..drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = size.shortestSide * .07,
      );
  }

  @override
  bool shouldRepaint(_CornerPainter old) => old.tile != tile || old.ink != ink;
}
