import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'mirror_image_rules.dart';
import 'mirror_image_session.dart';

class MirrorImageScreen extends StatelessWidget {
  const MirrorImageScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MirrorImageStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MirrorImageRun,
      MirrorImageSession,
      MirrorImageConflict
    >(
      initialSeed: initialSeed,
      title: copy.mirrorImageTitle,
      introduction: copy.mirrorImageIntro,
      resultTitle: copy.mirrorImageResult,
      resultSummary: (copy, run) =>
          copy.mirrorImageSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MirrorImageTier.values[index];
        return copy.mirrorImageScope(tier.rounds, tier.size, tier.marks);
      },
      practice: () => MirrorImageRun(MirrorImageDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeMirrorImage,
        latest: store.latestMirrorImage,
        start: (seed, tier) => store.startMirrorImage(
          seed: seed,
          tier: MirrorImageTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMirrorImage(session, action, activeMs: elapsed),
        saveTime: store.saveMirrorImageTime,
        discard: store.discardMirrorImage,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  MirrorImageRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final palette = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  final axis = switch (puzzle.axis) {
    MirrorAxis.vertical => copy.mirrorImageVertical,
    MirrorAxis.horizontal => copy.mirrorImageHorizontal,
    MirrorAxis.descending => copy.mirrorImageDescending,
    MirrorAxis.ascending => copy.mirrorImageAscending,
  };
  return [
    ChoiceHeading(copy.mirrorImagePrompt),
    const SizedBox(height: 5),
    Text(copy.mirrorImageAxis(axis)),
    const SizedBox(height: 8),
    Center(
      child: Semantics(
        container: true,
        image: true,
        label: copy.mirrorImageReference(_describe(copy, puzzle.reference)),
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            border: Border.all(color: palette.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: SizedBox.square(
              dimension: 144,
              child: _Grid(puzzle.reference, puzzle.axis),
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: 10),
    LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth >= 470 ? 3 : 2;
        final width = (limits.maxWidth - 7 * (columns - 1)) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final (index, pattern) in puzzle.options.indexed)
              SizedBox(
                width: width,
                child: _Candidate(
                  pattern: pattern,
                  axis: puzzle.axis,
                  index: index,
                  correct: run.reviewing && index == puzzle.answerIndex,
                  error:
                      run.reviewing &&
                      index == run.selected &&
                      index != puzzle.answerIndex,
                  onPressed: act == null || run.reviewing
                      ? null
                      : () => act('$index'),
                ),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 9),
      Text(copy.mirrorImageRule),
      for (final MapEntry(key: source, value: mark)
          in puzzle.reference.points.entries)
        Builder(
          builder: (context) {
            final size = puzzle.reference.size;
            final target = reflectedCell(source, size, puzzle.axis);
            return Text(
              copy.mirrorImageMapping(
                _markName(copy, mark),
                source ~/ size + 1,
                source % size + 1,
                target ~/ size + 1,
                target % size + 1,
              ),
            );
          },
        ),
    ],
  ];
}

String _markName(AppLocalizations copy, MirrorMark mark) => switch (mark) {
  MirrorMark.circle => copy.mirrorImageCircle,
  MirrorMark.square => copy.mirrorImageSquare,
  MirrorMark.diamond => copy.mirrorImageDiamond,
};

String _describe(AppLocalizations copy, MirrorPattern pattern) => [
  for (final MapEntry(key: cell, value: mark) in pattern.points.entries)
    copy.mirrorImageMark(
      _markName(copy, mark),
      cell ~/ pattern.size + 1,
      cell % pattern.size + 1,
    ),
].join(' · ');

class _Candidate extends StatelessWidget {
  const _Candidate({
    required this.pattern,
    required this.axis,
    required this.index,
    required this.correct,
    required this.error,
    required this.onPressed,
  });
  final MirrorPattern pattern;
  final MirrorAxis axis;
  final int index;
  final bool correct;
  final bool error;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final tag = correct
        ? copy.mirrorImageCorrect(index + 1)
        : error
        ? copy.mirrorImagePicked(index + 1)
        : copy.mirrorImageOption(index + 1);
    final (background, foreground) = correct
        ? (colors.primaryContainer, colors.onPrimaryContainer)
        : error
        ? (colors.errorContainer, colors.onErrorContainer)
        : (colors.surfaceContainerLowest, colors.onSurface);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.fromLTRB(6, 7, 6, 9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: foreground,
        disabledForegroundColor: foreground,
        side: BorderSide(
          color: correct
              ? colors.primary
              : error
              ? colors.error
              : colors.outlineVariant,
        ),
      ),
      child: Semantics(
        label: '$tag · ${_describe(copy, pattern)}',
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tag, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 122),
              child: AspectRatio(aspectRatio: 1, child: _Grid(pattern, axis)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid(this.pattern, this.axis);
  final MirrorPattern pattern;
  final MirrorAxis axis;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _MirrorPainter(pattern, axis, Theme.of(context).colorScheme),
    ),
  );
}

class _MirrorPainter extends CustomPainter {
  const _MirrorPainter(this.pattern, this.axis, this.colors);
  final MirrorPattern pattern;
  final MirrorAxis axis;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = math.min(size.width, size.height);
    const inset = 2.0;
    final board = edge - 2 * inset;
    final unit = board / pattern.size;
    final grid = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 1;
    for (var line = 0; line <= pattern.size; line++) {
      final offset = inset + line * unit;
      canvas.drawLine(
        Offset(offset, inset),
        Offset(offset, inset + board),
        grid,
      );
      canvas.drawLine(
        Offset(inset, offset),
        Offset(inset + board, offset),
        grid,
      );
    }
    final half = edge / 2;
    final end = inset + board;
    final (start, finish) = switch (axis) {
      MirrorAxis.vertical => (Offset(half, inset), Offset(half, end)),
      MirrorAxis.horizontal => (Offset(inset, half), Offset(end, half)),
      MirrorAxis.descending => (const Offset(inset, inset), Offset(end, end)),
      MirrorAxis.ascending => (Offset(end, inset), Offset(inset, end)),
    };
    final line = Paint()
      ..color = colors.onSurface
      ..strokeWidth = 1.65;
    for (var segment = 0; segment < 16; segment++) {
      canvas.drawLine(
        Offset.lerp(start, finish, segment / 16)!,
        Offset.lerp(start, finish, (segment + .62) / 16)!,
        line,
      );
    }
    final radius = unit * .28;
    for (final MapEntry(key: cell, value: mark) in pattern.points.entries) {
      final center = Offset(
        inset + (cell % pattern.size + .5) * unit,
        inset + (cell ~/ pattern.size + .5) * unit,
      );
      final ink = Paint()
        ..color = switch (mark) {
          MirrorMark.circle => colors.primary,
          MirrorMark.square => colors.tertiary,
          MirrorMark.diamond => colors.secondary,
        };
      switch (mark) {
        case MirrorMark.circle:
          canvas.drawCircle(center, radius, ink);
        case MirrorMark.square:
          canvas.drawRect(
            Rect.fromCenter(
              center: center,
              width: radius * 1.65,
              height: radius * 1.65,
            ),
            ink,
          );
        case MirrorMark.diamond:
          canvas.drawPath(
            Path()
              ..moveTo(center.dx, center.dy - radius * 1.18)
              ..lineTo(center.dx + radius * 1.18, center.dy)
              ..lineTo(center.dx, center.dy + radius * 1.18)
              ..lineTo(center.dx - radius * 1.18, center.dy)
              ..close(),
            ink,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_MirrorPainter oldDelegate) =>
      pattern.signature != oldDelegate.pattern.signature ||
      pattern.size != oldDelegate.pattern.size ||
      axis != oldDelegate.axis ||
      colors != oldDelegate.colors;
}
