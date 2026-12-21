import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  VisualSearchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  return [
    ChoiceHeading(copy.visualSearchPrompt),
    const SizedBox(height: 8),
    Semantics(
      label: copy.visualSearchReference(_describe(copy, puzzle.reference)),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Text(copy.focusTargetSample),
              Expanded(
                child: _Glyph(
                  mask: puzzle.reference,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (context, constraints) {
        const gap = 7.0;
        final columns = puzzle.columns;
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (index, mask) in puzzle.options.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: SizedBox(
                  width: width,
                  height: 63,
                  child: _option(context, copy, run, index, mask, act),
                ),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          run.correct
              ? copy.visualSearchRight(puzzle.answerIndex + 1)
              : copy.visualSearchReview(
                  run.selected! + 1,
                  puzzle.answerIndex + 1,
                ),
        ),
      ),
    ],
  ];
}

String _describe(AppLocalizations copy, int mask) => copy.visualSearchGlyph(
  VisualSearchPuzzle.markedPositions(mask).map((index) => index + 1).join(', '),
);

Widget _option(
  BuildContext context,
  AppLocalizations copy,
  VisualSearchRun run,
  int index,
  int mask,
  ValueChanged<String>? act,
) {
  final colors = Theme.of(context).colorScheme;
  final right = run.reviewing && index == run.puzzle.answerIndex;
  final wrong = run.reviewing && index == run.selected && !right;
  final fill = right
      ? colors.primaryContainer
      : wrong
      ? colors.errorContainer
      : colors.surfaceContainerLow;
  final ink = right
      ? colors.onPrimaryContainer
      : wrong
      ? colors.onErrorContainer
      : colors.onSurface;
  final description = copy.visualSearchTile(index + 1, _describe(copy, mask));
  final choose = act == null ? null : () => act(index.toRadixString(20));
  return Semantics(
    button: true,
    label: description,
    enabled: act != null,
    onTap: choose,
    excludeSemantics: true,
    child: OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(4),
        backgroundColor: fill,
        disabledBackgroundColor: fill,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Glyph(mask: mask, color: ink),
          if (right) const Positioned.fill(child: _Reticle()),
          if (right || wrong)
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                right ? CandyIcons.check : CandyIcons.cross,
                size: 14,
                color: ink,
              ),
            ),
        ],
      ),
    ),
  );
}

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

/// A targeting ring that closes in on the found tile, once.
class _Reticle extends StatelessWidget {
  const _Reticle();

  @override
  Widget build(BuildContext context) {
    final colour = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
          end: 1,
        ),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) =>
            CustomPaint(painter: _ReticlePainter(t, colour)),
      ),
    );
  }
}

class _ReticlePainter extends CustomPainter {
  const _ReticlePainter(this.t, this.colour);

  final double t;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * (.95 - .5 * t);
    final paint = Paint()
      ..color = colour.withValues(alpha: .35 + .5 * t)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(c, r, paint);
    for (var i = 0; i < 4; i++) {
      final a = i * 1.5708;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r - 4), c + dir * (r + 5), paint);
    }
  }

  @override
  bool shouldRepaint(_ReticlePainter old) => old.t != t;
}
