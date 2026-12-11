import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _MazeBoard(run: run, submit: submit),
        ),
      ],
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

class _MazeBoard extends StatelessWidget {
  const _MazeBoard({required this.run, required this.submit});

  final MazeNavigationRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final maze = run.maze;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    void move(MazeDirection direction) {
      final action = MazeNavigationRun.moveAction(direction);
      if (run.canApply(action)) submit(action);
    }

    final open = [
      for (final direction in MazeDirection.values)
        if (maze.step(run.position, direction) != null)
          directionName(copy, direction),
    ];
    final size = maze.size;
    final board = Semantics(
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
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, limits) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: run.reviewing
                ? null
                : (details) {
                    final unit = limits.maxWidth / size;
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
            child: RepaintBoundary(
              child: CustomPaint(
                painter: MazePainter(
                  maze: maze,
                  position: run.position,
                  trail: run.trail,
                  route: run.reviewing ? maze.route : null,
                  colors: Theme.of(context).colorScheme,
                ),
              ),
            ),
          ),
        ),
      ),
    );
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
        if (direction == null) return KeyEventResult.ignored;
        move(direction);
        return KeyEventResult.handled;
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChoiceHeading(
            !run.reviewing
                ? copy.mazeNavigationPrompt
                : run.correct
                ? copy.mazeNavigationSolved
                : copy.mazeNavigationUnsolved,
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: board,
            ),
          ),
          const SizedBox(height: 8),
          if (run.reviewing) ...[
            Text(
              run.correct
                  ? copy.mazeNavigationReview(run.steps, maze.shortest)
                  : copy.mazeNavigationMissed(maze.shortest),
            ),
            const SizedBox(height: 4),
            Text(copy.mazeNavigationRouteLegend),
          ] else ...[
            Text(copy.mazeNavigationSteps(run.steps, run.stepLimit)),
            const SizedBox(height: 8),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Column(
                  children: [
                    _Arrow(MazeDirection.up, run, perform),
                    Row(
                      children: [
                        Expanded(
                          child: _Arrow(MazeDirection.left, run, perform),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _Arrow(MazeDirection.right, run, perform),
                        ),
                      ],
                    ),
                    _Arrow(MazeDirection.down, run, perform),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: perform(MazeNavigationRun.forfeitAction),
                child: Text(copy.mazeNavigationForfeit),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow(this.direction, this.run, this.perform);

  final MazeDirection direction;
  final MazeNavigationRun run;
  final VoidCallback? Function(String) perform;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(96, 48)),
        onPressed: perform(MazeNavigationRun.moveAction(direction)),
        icon: Icon(switch (direction) {
          MazeDirection.up => Icons.arrow_upward,
          MazeDirection.right => Icons.arrow_forward,
          MazeDirection.down => Icons.arrow_downward,
          MazeDirection.left => Icons.arrow_back,
        }),
        label: Text(directionName(copy, direction)),
      ),
    );
  }
}

class MazePainter extends CustomPainter {
  MazePainter({
    required this.maze,
    required this.position,
    required this.trail,
    required this.route,
    required this.colors,
  });

  final Maze maze;
  final int position;
  final List<int> trail;
  final List<int>? route;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final count = maze.size;
    final unit = size.width / count;
    Offset centre(int cell) =>
        Offset((cell % count + .5) * unit, (cell ~/ count + .5) * unit);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLow,
    );
    final goal = Rect.fromCenter(
      center: centre(maze.exit),
      width: unit * .74,
      height: unit * .74,
    );
    canvas.drawRect(goal, Paint()..color = colors.tertiaryContainer);
    canvas.drawRect(
      goal,
      Paint()
        ..color = colors.tertiary
        ..style = PaintingStyle.stroke
        ..strokeWidth = (unit * .08).clamp(2, 4),
    );
    canvas.drawCircle(
      centre(maze.start),
      unit * .18,
      Paint()..color = colors.outline,
    );
    if (trail.isNotEmpty) {
      final path = Path()
        ..moveTo(centre(trail.first).dx, centre(trail.first).dy);
      for (final cell in [...trail.skip(1), position]) {
        path.lineTo(centre(cell).dx, centre(cell).dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = colors.primary.withValues(alpha: .45)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = unit * .16,
      );
    }
    final best = route;
    if (best != null) {
      final guide = Paint()
        ..color = colors.tertiary
        ..strokeWidth = unit * .1
        ..strokeCap = StrokeCap.round;
      for (var index = 0; index + 1 < best.length; index++) {
        final from = centre(best[index]), to = centre(best[index + 1]);
        canvas.drawLine(from, Offset.lerp(from, to, .55)!, guide);
      }
    }
    final wall = Paint()
      ..color = colors.onSurface
      ..strokeWidth = (unit * .09).clamp(2, 5)
      ..strokeCap = StrokeCap.square;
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
    canvas.drawCircle(
      centre(position),
      unit * .3,
      Paint()..color = colors.primary,
    );
    canvas.drawCircle(
      centre(position),
      unit * .3,
      Paint()
        ..color = colors.onPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(MazePainter oldDelegate) =>
      oldDelegate.maze != maze ||
      oldDelegate.position != position ||
      oldDelegate.trail.length != trail.length ||
      oldDelegate.route != route ||
      oldDelegate.colors != colors;
}
