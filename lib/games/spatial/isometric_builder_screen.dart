import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'block_board.dart';
import 'isometric_builder_rules.dart';
import 'isometric_builder_session.dart';

class IsometricBuilderScreen extends StatelessWidget {
  const IsometricBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final IsometricBuilderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      IsometricBuilderRun,
      IsometricBuilderSession,
      IsometricBuilderConflict
    >(
      initialSeed: initialSeed,
      title: copy.isometricBuilderTitle,
      introduction: copy.isometricBuilderIntro,
      resultTitle: copy.isometricBuilderResult,
      resultSummary: (copy, run) =>
          copy.isometricBuilderSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = IsometricBuilderTier.values[index];
        return copy.isometricBuilderScope(tier.rounds, tier.side, tier.layers);
      },
      practice: () => IsometricBuilderRun(IsometricBuilderDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeIsometricBuilder,
        latest: store.latestIsometricBuilder,
        start: (seed, tier) => store.startIsometricBuilder(
          seed: seed,
          tier: IsometricBuilderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveIsometricBuilder(session, action, activeMs: elapsed),
        saveTime: store.saveIsometricBuilderTime,
        discard: store.discardIsometricBuilder,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  IsometricBuilderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final side = puzzle.side;
  final face = PlayTheme.of(context).face(run.round);
  final off = run.mismatched;
  int sum(List<int> heights) => heights.fold(0, (sum, height) => sum + height);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.isometricBuilderPrompt,
    solved: copy.isometricBuilderMatched,
    failed: copy.isometricBuilderMismatch,
    note: run.reviewing && !run.correct
        ? copy.isometricBuilderDiffer(
            [
              if (off.top) copy.isometricBuilderTopView,
              if (off.front) copy.isometricBuilderFrontView,
              if (off.right) copy.isometricBuilderRightView,
            ].join(', '),
          )
        : null,
    noteLines: 2,
    help: run.exhausted
        ? copy.blockConstructionLimit
        : copy.isometricBuilderOrientation,
    helpLines: 3,
    check: (copy.isometricBuilderCheck, IsometricBuilderRun.checkAction),
    quiet: [
      (copy.blockConstructionUndo, IsometricBuilderRun.undoAction),
      (copy.blockConstructionClear, IsometricBuilderRun.clearAction),
    ],
    minBoard: 390,
    board: (send, press) {
      final views = _Views(run: run, face: face);
      final mine = BlockModelWell(
        title: copy.isometricBuilderBuild,
        caption: copy.blockConstructionCount(sum(run.built)),
        side: side,
        heights: run.built,
        layers: puzzle.layers,
        face: face,
        verdict: run.reviewing ? run.correct : null,
      );
      final keys = LayerKeys(
        layers: puzzle.layers,
        layer: run.layer,
        press: press,
      );
      final grid = run.reviewing && !run.correct
          ? BlockModelWell(
              title: copy.isometricBuilderTarget,
              caption: copy.blockConstructionCount(sum(puzzle.target)),
              side: side,
              heights: puzzle.target,
              layers: puzzle.layers,
              face: face,
              verdict: true,
            )
          : LayerGrid(
              side: side,
              cell: run.cell,
              face: face,
              send: run.reviewing ? null : send,
            );
      final editor = Column(
        spacing: 8,
        children: [
          Expanded(
            child: Row(
              spacing: 10,
              children: [
                Expanded(flex: 4, child: mine),
                Expanded(flex: 5, child: grid),
              ],
            ),
          ),
          SizedBox(height: 50, child: keys),
        ],
      );
      return PlayFrame.sideways(context)
          ? Row(
              spacing: 12,
              children: [
                Expanded(flex: 4, child: views),
                Expanded(flex: 5, child: editor),
              ],
            )
          : Column(
              spacing: 10,
              children: [
                Expanded(flex: 5, child: views),
                Expanded(flex: 10, child: editor),
              ],
            );
    },
  );
}

/// The three views to fulfil.
class _Views extends StatelessWidget {
  const _Views({required this.run, required this.face});

  final IsometricBuilderRun run;
  final Color face;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final views = puzzle.views;
    final side = puzzle.side;
    final tone = PlayTheme.of(context);
    final right = views.right.reversed.toList();
    final off = run.mismatched;
    final top = [
      for (var row = 0; row < side; row++)
        [
          for (var column = 0; column < side; column++)
            views.top[row * side + column] ? '1' : '0',
        ].join(' '),
    ].join(' · ');
    Widget view(
      String title,
      String label,
      bool wrong,
      List<bool> filled,
      int rows,
    ) => Expanded(
      child: ModelWell(
        title: title,
        label: label,
        verdict: run.reviewing ? !wrong : null,
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: CustomPaint(
                painter: _ViewPainter(
                  filled: filled,
                  columns: side,
                  rows: rows,
                  face: face,
                  tone: tone,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    List<bool> profile(List<int> heights) => [
      for (var level = puzzle.layers; level > 0; level--)
        for (final height in heights) height >= level,
    ];
    return Row(
      spacing: 8,
      textDirection: TextDirection.ltr,
      children: [
        view(
          copy.isometricBuilderTopView,
          copy.isometricBuilderTopLabel(top),
          off.top,
          views.top,
          side,
        ),
        view(
          copy.isometricBuilderFrontView,
          copy.isometricBuilderFrontLabel(views.front.join(' ')),
          off.front,
          profile(views.front),
          puzzle.layers,
        ),
        view(
          copy.isometricBuilderRightView,
          copy.isometricBuilderRightLabel(right.join(' ')),
          off.right,
          profile(right),
          puzzle.layers,
        ),
      ],
    );
  }
}

/// Blocks seen from one side, standing on the lower edge.
class _ViewPainter extends CustomPainter {
  const _ViewPainter({
    required this.filled,
    required this.columns,
    required this.rows,
    required this.face,
    required this.tone,
  });

  final List<bool> filled;
  final int columns, rows;
  final Color face;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / (columns > rows ? columns : rows);
    final left = (size.width - unit * columns) / 2;
    final top = size.height - unit * rows;
    for (final (i, on) in filled.indexed) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left + i % columns * unit,
          top + i ~/ columns * unit,
          unit,
          unit,
        ).deflate(1.5),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, Paint()..color = on ? face : tone.ground);
      if (!on && tone.outline == null) continue;
      canvas.drawRRect(
        rect,
        Paint()
          ..color = on ? PlayTone.onFace : tone.outline!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    // The front, as in the drawings of the model.
    canvas.drawLine(
      Offset(left, size.height + 2),
      Offset(size.width - left, size.height + 2),
      Paint()
        ..color = tone.ink
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_ViewPainter old) => true;
}
