import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'visual_search_rules.dart';
import 'visual_search_session.dart';

class VisualSearchScreen extends StatelessWidget {
  const VisualSearchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VisualSearchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VisualSearchRun,
      VisualSearchSession,
      VisualSearchConflict
    >(
      initialSeed: initialSeed,
      title: copy.visualSearchTitle,
      introduction: copy.visualSearchIntro,
      resultTitle: copy.visualSearchResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = VisualSearchTier.values[index];
        return copy.focusTargetSize(tier.rounds, tier.tiles);
      },
      practice: () => VisualSearchRun(const VisualSearchDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeVisualSearch,
        latest: store.latestVisualSearch,
        start: (seed, tier) => store.startVisualSearch(
          seed: seed,
          tier: VisualSearchTier.values[tier],
        ),
        save: (previous, action, elapsed) =>
            store.saveVisualSearch(previous, action, activeMs: elapsed),
        saveTime: store.saveVisualSearchTime,
        discard: store.discardVisualSearch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  VisualSearchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final ask = PlayAsk(copy.visualSearchPrompt);
  final verdict = !run.reviewing
      ? null
      : run.correct
      ? copy.visualSearchRight(puzzle.answerIndex + 1)
      : copy.visualSearchReview(run.selected! + 1, puzzle.answerIndex + 1);
  final wrong = PlayAsk(
    copy.visualSearchPrompt,
    note: copy.visualSearchReview(20, 20),
  );
  return PlayRound(
    ask: run.reviewing && !run.correct
        ? PlayAsk(copy.visualSearchPrompt, note: verdict)
        : ask,
    asks: [ask, wrong],
    said: verdict,
    minBoard: SampleBoard.least(
      (puzzle.options.length / puzzle.columns).ceil() * 57.0 + 24,
    ),
    board: SampleBoard(
      label: copy.visualSearchReference(_describe(copy, puzzle.reference)),
      sample: _Glyph(mask: puzzle.reference, color: PlayTone.onFace),
      board: PlayGrid(
        count: puzzle.options.length,
        columns: puzzle.columns,
        maxAspect: 1.25,
        builder: (context, i) => PlayPiece(
          order: i,
          look: gradedLook(
            i,
            answer: puzzle.answerIndex,
            chosen: run.selected,
            graded: run.reviewing,
          ),
          face: PlayTheme.of(context).face(run.round),
          settles: i == run.selected,
          label: copy.visualSearchTile(
            i + 1,
            _describe(copy, puzzle.options[i]),
          ),
          onTap: act == null || run.reviewing
              ? null
              : () => act(i.toRadixString(20)),
          content: (look, ink) => MarkFace(
            look,
            ink,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: _Glyph(mask: puzzle.options[i], color: ink),
            ),
          ),
        ),
      ),
    ),
  );
}

String _describe(AppLocalizations copy, int mask) => copy.visualSearchGlyph(
  VisualSearchPuzzle.markedPositions(mask).map((index) => index + 1).join(', '),
);

class _Glyph extends StatelessWidget {
  const _Glyph({required this.mask, required this.color});

  final int mask;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _GlyphPainter(mask, color), size: Size.infinite);
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.mask, this.color);

  final int mask;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const rows = VisualSearchPuzzle.glyphRows;
    const columns = VisualSearchPuzzle.glyphColumns;
    final step = math.min(size.width / columns, size.height / rows) * 0.85;
    final origin = Offset(
      (size.width - columns * step) / 2,
      (size.height - rows * step) / 2,
    );
    final solid = Paint()..color = color;
    final outline = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var index = 0; index < rows * columns; index++) {
      final x = origin.dx + (index % columns) * step + 1;
      final y = origin.dy + (index ~/ columns) * step + 1;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, step - 2, step - 2),
          const Radius.circular(1.5),
        ),
        mask & (1 << index) != 0 ? solid : outline,
      );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.mask != mask || oldDelegate.color != color;
}
