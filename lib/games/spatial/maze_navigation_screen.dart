import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'maze_navigation_rules.dart';
import 'maze_navigation_session.dart';

class MazeNavigationScreen extends StatelessWidget {
  const MazeNavigationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MazeNavigationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MazeNavigationRun,
      MazeNavigationSession,
      MazeNavigationConflict
    >(
      initialSeed: initialSeed,
      title: copy.mazeNavigationTitle,
      introduction: copy.mazeNavigationIntro,
      resultTitle: copy.mazeNavigationResult,
      resultSummary: (copy, run) => copy.mazeNavigationSummary(
        run.solved,
        run.roundCount,
        run.efficiency,
      ),
      tierDescription: (index) {
        final tier = MazeNavigationTier.values[index];
        return copy.mazeNavigationScope(tier.rounds, tier.size, tier.loops);
      },
      practice: () => MazeNavigationRun(MazeNavigationDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMazeNavigation,
        latest: store.latestMazeNavigation,
        start: (seed, tier) => store.startMazeNavigation(
          seed: seed,
          tier: MazeNavigationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMazeNavigation(session, action, activeMs: elapsed),
        saveTime: store.saveMazeNavigationTime,
        discard: store.discardMazeNavigation,
      ),
    );
  }
}

String directionName(AppLocalizations copy, MazeDirection direction) =>
    switch (direction) {
      MazeDirection.up => copy.mazeNavigationUp,
      MazeDirection.right => copy.mazeNavigationRight,
      MazeDirection.down => copy.mazeNavigationDown,
      MazeDirection.left => copy.mazeNavigationLeft,
    };

PlayRound _play(
  BuildContext context,
  MazeNavigationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final maze = run.maze;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.mazeNavigationPrompt,
    solved: copy.mazeNavigationSolved,
    failed: copy.mazeNavigationUnsolved,
    note: !run.reviewing
        ? copy.mazeNavigationSteps(run.steps, run.stepLimit)
        : run.correct
        ? copy.mazeNavigationReview(run.steps, maze.shortest)
        : copy.mazeNavigationMissed(maze.shortest),
    noteLines: 2,
    // Takes the place of the legend while playing.
    under: BoardNote(
      run.reviewing ? copy.mazeNavigationRouteLegend : null,
      lines: 1,
    ),
    undo: (copy.mazeNavigationForfeit, MazeNavigationRun.forfeitAction),
    minBoard: 370,
    hold: 2000,
    board: (send, press) => BoardAndPad(
      padHeight: 58,
      board: _Maze(run: run, send: send),
      pad: (_) => ArrowPad(
        label: (direction) => direction,
        action: (i) => MazeNavigationRun.moveAction(MazeDirection.values[i]),
        press: (i) =>
            press(MazeNavigationRun.moveAction(MazeDirection.values[i])),
      ),
    ),
  );
}

class _Maze extends StatelessWidget {
  const _Maze({required this.run, required this.send});

  final MazeNavigationRun run;
  final ValueChanged<String> send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final maze = run.maze;
    final size = maze.size;
    void move(MazeDirection direction) {
      final action = MazeNavigationRun.moveAction(direction);
      if (run.canApply(action)) send(action);
    }

    final open = [
      for (final direction in MazeDirection.values)
        if (maze.step(run.position, direction) != null)
          directionName(copy, direction),
    ];
    return Focus(
      autofocus: true,
      includeSemantics: false,
      onKeyEvent: (node, event) {
        if (event is KeyUpEvent) return KeyEventResult.ignored;
        final direction = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowUp => MazeDirection.up,
          LogicalKeyboardKey.arrowRight => MazeDirection.right,
          LogicalKeyboardKey.arrowDown => MazeDirection.down,
          LogicalKeyboardKey.arrowLeft => MazeDirection.left,
          _ => null,
        };
        if (direction == null || run.reviewing) return KeyEventResult.ignored;
        move(direction);
        return KeyEventResult.handled;
      },
      child: Semantics(
        container: true,
        image: true,
        label: copy.mazeNavigationMap(
          size,
          run.position ~/ size + 1,
          run.position % size + 1,
          maze.exit ~/ size + 1,
          maze.exit % size + 1,
          open.isEmpty ? copy.mazeNavigationNone : open.join(', '),
        ),
        excludeSemantics: true,
        child: PlayScene(
          most: 560,
          pad: 8,
          painter: (box, tone) => MazePainter(
            maze: maze,
            trail: [...run.trail, run.position],
            route: run.reviewing ? maze.route : null,
            tone: tone,
          ),
          layers: (box) {
            final unit = box.width / size;
            Rect at(int cell) => Rect.fromCenter(
              center: Offset(
                (cell % size + .5) * unit,
                (cell ~/ size + .5) * unit,
              ),
              width: unit * .68,
              height: unit * .68,
            );
            return [
              Positioned.fromRect(
                rect: at(maze.exit),
                child: SceneSlab(
                  flat: true,
                  face: run.correct ? PlayTone.right : PlayTone.pop,
                  child: CellIcon(
                    Icons.flag_rounded,
                    run.correct ? PlayTone.onVerdict : PlayTone.onFace,
                    size: .8,
                  ),
                ),
              ),
              SceneMove(
                rect: at(run.position),
                child: SceneSlab(
                  round: true,
                  face: !run.reviewing
                      ? PlayTone.lit
                      : run.correct
                      ? PlayTone.right
                      : PlayTone.wrong,
                  child: run.reviewing
                      ? VerdictMark(
                          run.correct,
                          1,
                          PlayTone.onVerdict,
                          unit * .3,
                        )
                      : null,
                ),
              ),
            ];
          },
          wrap: (box, scene) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: run.reviewing
                ? null
                : (details) {
                    final unit = box.width / size;
                    final row = (details.localPosition.dy / unit).floor();
                    final column = (details.localPosition.dx / unit).floor();
                    final here = run.position;
                    for (final direction in MazeDirection.values) {
                      if (row == here ~/ size + direction.rows &&
                          column == here % size + direction.columns) {
                        move(direction);
                      }
                    }
                  },
            child: scene,
          ),
        ),
      ),
    );
  }
}

class MazePainter extends CustomPainter {
  MazePainter({
    required this.maze,
    required this.trail,
    required this.route,
    required this.tone,
  });

  final Maze maze;
  final List<int> trail;
  final List<int>? route;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final count = maze.size;
    final unit = size.width / count;
    Offset centre(int cell) =>
        Offset((cell % count + .5) * unit, (cell ~/ count + .5) * unit);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
        Paint()..color = tone.ground,
      )
      ..drawCircle(
        centre(maze.start),
        unit * .16,
        Paint()..color = tone.ink.withValues(alpha: .5),
      );
    if (trail.length > 1) {
      final path = Path()
        ..moveTo(centre(trail.first).dx, centre(trail.first).dy);
      for (final cell in trail.skip(1)) {
        path.lineTo(centre(cell).dx, centre(cell).dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = PlayTone.lit.withValues(alpha: .6)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = unit * .24,
      );
    }
    if (route case final route?) {
      for (var i = 0; i + 1 < route.length; i++) {
        final from = centre(route[i]), to = centre(route[i + 1]);
        for (final (color, width) in [
          (tone.dark ? PlayTone.onVerdict : PlayTone.onFace, unit * .15 + 3),
          (const Color(0xff2fae68), unit * .15),
        ]) {
          canvas.drawLine(
            Offset.lerp(from, to, .12)!,
            Offset.lerp(from, to, .55)!,
            Paint()
              ..color = color
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round,
          );
        }
      }
    }
    final wall = Paint()
      ..color = tone.ink
      ..strokeWidth = (unit * .1).clamp(3, 6)
      ..strokeCap = StrokeCap.round;
    for (var cell = 0; cell < count * count; cell++) {
      final x = cell % count * unit, y = cell ~/ count * unit;
      if (!maze.open(cell, MazeDirection.up)) {
        canvas.drawLine(Offset(x, y), Offset(x + unit, y), wall);
      }
      if (!maze.open(cell, MazeDirection.left)) {
        canvas.drawLine(Offset(x, y), Offset(x, y + unit), wall);
      }
      if (cell % count == count - 1 && !maze.open(cell, MazeDirection.right)) {
        canvas.drawLine(Offset(x + unit, y), Offset(x + unit, y + unit), wall);
      }
      if (cell ~/ count == count - 1 && !maze.open(cell, MazeDirection.down)) {
        canvas.drawLine(Offset(x, y + unit), Offset(x + unit, y + unit), wall);
      }
    }
  }

  @override
  bool shouldRepaint(MazePainter old) =>
      old.maze != maze ||
      old.trail.length != trail.length ||
      old.route != route ||
      old.tone != tone;
}
