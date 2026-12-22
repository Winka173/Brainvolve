import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  MirrorImageRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final axis = switch (puzzle.axis) {
    MirrorAxis.vertical => copy.mirrorImageVertical,
    MirrorAxis.horizontal => copy.mirrorImageHorizontal,
    MirrorAxis.descending => copy.mirrorImageDescending,
    MirrorAxis.ascending => copy.mirrorImageAscending,
  };
  final size = puzzle.reference.size;
  final ask = PlayAsk(copy.mirrorImagePrompt, note: copy.mirrorImageAxis(axis));
  return pickRound(
    context,
    ask: ask,
    wrong: PlayAsk(copy.mirrorImageRule, note: copy.mirrorImageAxis(axis)),
    said: [
      if (run.correct)
        copy.mirrorImageCorrect(puzzle.answerIndex + 1)
      else
        copy.mirrorImageRule,
      for (final MapEntry(key: source, value: mark)
          in puzzle.reference.points.entries)
        () {
          final target = reflectedCell(source, size, puzzle.axis);
          return copy.mirrorImageMapping(
            _markName(copy, mark),
            source ~/ size + 1,
            source % size + 1,
            target ~/ size + 1,
            target % size + 1,
          );
        }(),
    ].join('. '),
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.options.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) {
        final tag = run.reviewing && index == puzzle.answerIndex
            ? copy.mirrorImageCorrect(index + 1)
            : index == run.selected
            ? copy.mirrorImagePicked(index + 1)
            : copy.mirrorImageOption(index + 1);
        return '$tag · ${_describe(copy, puzzle.options[index])}';
      },
      pad: .08,
      content: (index, ink) => _Grid(puzzle.options[index], puzzle.axis),
      stimulus: PlayStimulus(
        aspect: 1.7,
        least: 140,
        label: copy.mirrorImageReference(_describe(copy, puzzle.reference)),
        child: Builder(
          builder: (context) => PlayInk(
            PlayTheme.of(context).ink,
            child: _Grid(puzzle.reference, puzzle.axis),
          ),
        ),
      ),
    ),
  );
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

class _Grid extends StatelessWidget {
  const _Grid(this.pattern, this.axis);
  final MirrorPattern pattern;
  final MirrorAxis axis;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,

    painter: _MirrorPainter(pattern, axis, Theme.of(context).colorScheme),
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
    canvas.translate((size.width - edge) / 2, (size.height - edge) / 2);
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
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (edge * .02).clamp(1.6, 3.5);
    for (var segment = 0; segment < 16; segment++) {
      canvas.drawLine(
        Offset.lerp(start, finish, segment / 16)!,
        Offset.lerp(start, finish, (segment + .62) / 16)!,
        line,
      );
    }
    final radius = unit * .33;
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
