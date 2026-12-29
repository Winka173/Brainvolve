import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'paper_folding_rules.dart';
import 'paper_folding_session.dart';

class PaperFoldingScreen extends StatelessWidget {
  const PaperFoldingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PaperFoldingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PaperFoldingRun,
      PaperFoldingSession,
      PaperFoldingConflict
    >(
      initialSeed: initialSeed,
      title: copy.paperFoldingTitle,
      introduction: copy.paperFoldingIntro,
      resultTitle: copy.paperFoldingResult,
      resultSummary: (copy, run) =>
          copy.paperFoldingSummary(run.found, run.misses, run.extras),
      tierDescription: (index) {
        final tier = PaperFoldingTier.values[index];
        return copy.paperFoldingScope(
          tier.rounds,
          tier.size,
          tier.folds,
          tier.punches,
        );
      },
      practice: () => PaperFoldingRun(PaperFoldingDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePaperFolding,
        latest: store.latestPaperFolding,
        start: (seed, tier) => store.startPaperFolding(
          seed: seed,
          tier: PaperFoldingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePaperFolding(session, action, activeMs: elapsed),
        saveTime: store.savePaperFoldingTime,
        discard: store.discardPaperFolding,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  PaperFoldingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final fold = run.answering || run.punching ? null : puzzle.folds[run.step];
  final found = run.marked.intersection(puzzle.solution).length;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: run.answering
        ? copy.paperFoldingPrompt
        : fold == null
        ? copy.paperFoldingPunch
        : copy.paperFoldingStep(run.step + 1, puzzle.folds.length),
    solved: copy.paperFoldingReview,
    failed: copy.paperFoldingReview,
    more: [
      PlayAsk(copy.paperFoldingPrompt, note: ' '),
      PlayAsk(copy.paperFoldingPunch, note: copy.paperFoldingPunchInstruction),
    ],
    note: run.reviewing
        ? copy.paperFoldingBoardGrade(
            found,
            puzzle.solution.length,
            run.marked.length - found,
          )
        : run.answering
        ? copy.paperFoldingMarked(run.marked.length)
        : fold == null
        ? copy.paperFoldingPunchInstruction
        : _direction(copy, fold.direction),
    under: BoardNote(
      run.reviewing
          ? [
              for (final (i, fold) in puzzle.folds.indexed)
                copy.paperFoldingRecap(i + 1, _direction(copy, fold.direction)),
              for (final (row, column) in puzzle.punches)
                copy.paperFoldingPunchAt(row + 1, column + 1),
            ].join(' ')
          : null,
      lines: puzzle.folds.length + 1,
    ),
    hold: 2200,
    check: run.answering
        ? (copy.paperFoldingCheck, PaperFoldingRun.checkAction)
        : (
            fold == null
                ? copy.paperFoldingBeginMarking
                : copy.paperFoldingNext,
            PaperFoldingRun.foldAction,
          ),
    quiet: [
      (
        run.answering ? copy.paperFoldingInspect : copy.paperFoldingPrevious,
        PaperFoldingRun.previousFoldAction,
      ),
    ],
    minBoard: math.min(puzzle.size * 48.5 + 14, 300) + puzzle.folds.length * 18,
    board: (send, press) => run.answering
        ? _Holes(run: run, send: send)
        : AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.center,
              children: [
                for (final old in previous) ExcludeSemantics(child: old),
                ?current,
              ],
            ),
            child: _Sheet(
              key: ValueKey(run.step),
              puzzle: puzzle,
              bounds: fold?.before ?? puzzle.folded,
              fold: fold,
              punches: fold == null ? puzzle.punches : const {},
            ),
          ),
  );
}

String _direction(AppLocalizations copy, PaperFoldDirection direction) =>
    switch (direction) {
      PaperFoldDirection.left => copy.paperFoldingLeft,
      PaperFoldDirection.right => copy.paperFoldingRight,
      PaperFoldDirection.up => copy.paperFoldingUp,
      PaperFoldDirection.down => copy.paperFoldingDown,
    };

/// The sheet as it lies folded so far, with the next crease.
class _Sheet extends StatelessWidget {
  const _Sheet({
    super.key,
    required this.puzzle,
    required this.bounds,
    required this.fold,
    required this.punches,
  });

  final PaperFoldingPuzzle puzzle;
  final SheetBounds bounds;
  final PaperFold? fold;
  final Set<PaperCell> punches;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Semantics(
      excludeSemantics: true,
      container: true,
      label: [
        copy.paperFoldingBounds(
          bounds.top + 1,
          bounds.bottom,
          bounds.left + 1,
          bounds.right,
        ),
        for (final (row, column) in punches)
          copy.paperFoldingPunchAt(row + 1, column + 1),
      ].join(' '),
      child: PlayScene(
        most: puzzle.size * 84 + 14,
        pad: 7,
        painter: (size, tone) => _SheetPainter(
          size: puzzle.size,
          bounds: bounds,
          fold: fold,
          punches: punches,
          tone: tone,
        ),
      ),
    );
  }
}

class _SheetPainter extends CustomPainter {
  const _SheetPainter({
    required this.size,
    required this.bounds,
    required this.fold,
    required this.punches,
    required this.tone,
  });

  final int size;
  final SheetBounds bounds;
  final PaperFold? fold;
  final Set<PaperCell> punches;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size box) {
    final unit = box.width / size;
    Rect area(SheetBounds b) => Rect.fromLTRB(
      b.left * unit,
      b.top * unit,
      b.right * unit,
      b.bottom * unit,
    );
    // Where the open sheet was.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & box).deflate(1),
        const Radius.circular(8),
      ),
      Paint()
        ..color = tone.ink.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final paper = area(bounds);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          paper.shift(const Offset(0, 4)),
          const Radius.circular(6),
        ),
        Paint()..color = PlayTone.edge(PlayTone.plain),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(paper, const Radius.circular(6)),
        Paint()..color = PlayTone.plain,
      );
    final fold = this.fold;
    final landing = fold?.after;
    if (landing != null) {
      // The half that is about to turn over.
      final stays = area(landing);
      final flap = Path.combine(
        PathOperation.difference,
        Path()..addRect(paper),
        Path()..addRect(stays),
      );
      canvas.drawPath(flap, Paint()..color = const Color(0xffffc98a));
    }
    final line = Paint()
      ..color = PlayTone.onFace.withValues(alpha: .22)
      ..strokeWidth = 1.5;
    for (var i = bounds.left; i <= bounds.right; i++) {
      canvas.drawLine(
        Offset(i * unit, paper.top),
        Offset(i * unit, paper.bottom),
        line,
      );
    }
    for (var i = bounds.top; i <= bounds.bottom; i++) {
      canvas.drawLine(
        Offset(paper.left, i * unit),
        Offset(paper.right, i * unit),
        line,
      );
    }
    for (final (row, column) in punches) {
      canvas.drawCircle(
        Offset((column + .5) * unit, (row + .5) * unit),
        unit * .27,
        Paint()..color = PlayTone.onFace,
      );
    }
    if (fold == null) return;
    final at = fold.crease * unit;
    final (from, to) = fold.vertical
        ? (Offset(at, paper.top), Offset(at, paper.bottom))
        : (Offset(paper.left, at), Offset(paper.right, at));
    final pen = Paint()
      ..color = PlayTone.onFace
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    for (var dash = 0; dash < 12; dash++) {
      canvas.drawLine(
        Offset.lerp(from, to, (dash + .2) / 12)!,
        Offset.lerp(from, to, (dash + .7) / 12)!,
        pen,
      );
    }
    // The way it goes, over the crease.
    final way = switch (fold.direction) {
      PaperFoldDirection.left => const Offset(-1, 0),
      PaperFoldDirection.right => const Offset(1, 0),
      PaperFoldDirection.up => const Offset(0, -1),
      PaperFoldDirection.down => const Offset(0, 1),
    };
    final middle = Offset.lerp(from, to, .5)!;
    final long = unit * .95;
    final tail = middle - way * long, tip = middle + way * long;
    final side = Offset(-way.dy, way.dx);
    for (final (color, width) in [
      (PlayTone.onFace, 13.0),
      (PlayTone.lit, 7.0),
    ]) {
      final arrow = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width;
      canvas
        ..drawLine(tail, tip, arrow)
        ..drawPath(
          Path()..addPolygon([
            tip - (way - side) * 15,
            tip,
            tip - (way + side) * 15,
          ], false),
          arrow,
        );
    }
  }

  @override
  bool shouldRepaint(_SheetPainter old) => true;
}

/// The open sheet, to mark its holes on.
class _Holes extends StatelessWidget {
  const _Holes({required this.run, required this.send});

  final PaperFoldingRun run;
  final ValueChanged<String> send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final n = run.puzzle.size;
    final marked = run.marked;
    final solution = run.puzzle.solution;
    PaperCell at(int i) => (i ~/ n, i % n);
    bool missed(int i) =>
        run.reviewing && solution.contains(at(i)) && !marked.contains(at(i));
    return PlayCells(
      rows: n,
      columns: n,
      onTap: run.reviewing
          ? null
          : (i) => send(PaperFoldingRun.markAction(at(i), n)),
      cellKey: (i) => actionKey(PaperFoldingRun.markAction(at(i), n)),
      toggles: (i) => marked.contains(at(i)),
      verdict: (i) => run.reviewing && marked.contains(at(i))
          ? solution.contains(at(i))
          : null,
      label: (i) => copy.paperFoldingCell(
        i ~/ n + 1,
        i % n + 1,
        !run.reviewing
            ? marked.contains(at(i))
                  ? copy.paperFoldingSelected
                  : copy.paperFoldingBlank
            : missed(i)
            ? copy.paperFoldingMissed
            : marked.contains(at(i))
            ? solution.contains(at(i))
                  ? copy.paperFoldingFound
                  : copy.paperFoldingExtra
            : copy.paperFoldingBlank,
      ),
      cell: (i) {
        final on = marked.contains(at(i));
        return PlayCell(
          face: on ? PlayTone.lit : PlayTone.plain,
          value: on ? 1 : null,
          content: !on && !missed(i)
              ? null
              : (ink) => FractionallySizedBox(
                  widthFactor: missed(i) ? .86 : .5,
                  heightFactor: missed(i) ? .86 : .5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: missed(i) ? null : ink,
                      border: missed(i)
                          ? Border.all(color: PlayTone.right, width: 4)
                          : null,
                    ),
                    child: missed(i)
                        ? const Center(
                            child: VerdictMark(true, 1, PlayTone.right, 14),
                          )
                        : null,
                  ),
                ),
        );
      },
    );
  }
}
