import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'object_orientation_rules.dart';
import 'landmark_shapes.dart';
import 'object_orientation_session.dart';

class ObjectOrientationScreen extends StatelessWidget {
  const ObjectOrientationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ObjectOrientationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ObjectOrientationRun,
      ObjectOrientationSession,
      ObjectOrientationConflict
    >(
      initialSeed: initialSeed,
      title: copy.objectOrientationTitle,
      introduction: copy.objectOrientationIntro,
      resultTitle: copy.objectOrientationResult,
      resultSummary: (copy, run) =>
          copy.objectOrientationSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ObjectOrientationTier.values[index];
        return copy.objectOrientationScope(
          tier.rounds,
          tier.directions,
          tier.turns,
        );
      },
      practice: () => ObjectOrientationRun(ObjectOrientationDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeObjectOrientation,
        latest: store.latestObjectOrientation,
        start: (seed, tier) => store.startObjectOrientation(
          seed: seed,
          tier: ObjectOrientationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveObjectOrientation(session, action, activeMs: elapsed),
        saveTime: store.saveObjectOrientationTime,
        discard: store.discardObjectOrientation,
      ),
    );
  }
}

String headingName(AppLocalizations copy, Heading heading) => switch (heading) {
  Heading.north => copy.objectOrientationNorth,
  Heading.east => copy.objectOrientationEast,
  Heading.south => copy.objectOrientationSouth,
  _ => copy.objectOrientationWest,
};

String directionName(AppLocalizations copy, RelativeDirection direction) =>
    switch (direction) {
      RelativeDirection.ahead => copy.objectOrientationAhead,
      RelativeDirection.aheadRight => copy.objectOrientationAheadRight,
      RelativeDirection.right => copy.objectOrientationRight,
      RelativeDirection.behindRight => copy.objectOrientationBehindRight,
      RelativeDirection.behind => copy.objectOrientationBehind,
      RelativeDirection.behindLeft => copy.objectOrientationBehindLeft,
      RelativeDirection.left => copy.objectOrientationLeft,
      RelativeDirection.aheadLeft => copy.objectOrientationAheadLeft,
    };

PlayRound _play(
  BuildContext context,
  ObjectOrientationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final landmarks = puzzle.landmarks
      .map(
        (item) => copy.objectOrientationLandmark(
          shapeName(copy, item.shape),
          item.row + 1,
          item.column + 1,
        ),
      )
      .join('; ');
  final turns = puzzle.turns
      .map(
        (turn) => switch (turn) {
          ObjectOrientationTurn.left => copy.objectOrientationTurnLeft,
          ObjectOrientationTurn.right => copy.objectOrientationTurnRight,
          ObjectOrientationTurn.around => copy.objectOrientationTurnAround,
        },
      )
      .join(', ');
  final target = shapeName(copy, puzzle.goal.shape);
  final facing = copy.objectOrientationFacing(headingName(copy, puzzle.facing));
  final turned = turns.isEmpty ? null : copy.objectOrientationTurns(turns);
  final answer = copy.objectOrientationAnswer(
    target,
    directionName(copy, puzzle.answer),
  );
  return pickRound(
    context,
    ask: PlayAsk(
      copy.objectOrientationPrompt(target),
      note: facing,
      line: turned,
    ),
    right: PlayAsk(copy.objectOrientationCorrect, note: facing, line: turned),
    wrong: PlayAsk(
      copy.objectOrientationIncorrect,
      note: answer,
      line: turned == null ? facing : '$facing $turned',
    ),
    said: answer,
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.options.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: ObjectOrientationRun.answerAction,
      label: (index) => directionName(copy, puzzle.options[index]),
      columns: 3,
      places: [
        for (final direction in _rose)
          if (direction == null || !puzzle.options.contains(direction))
            null
          else
            puzzle.options.indexOf(direction),
      ],
      pad: .06,
      content: (index, ink) => _Direction(puzzle.options[index]),
      stimulus: PlayStimulus(
        aspect: 1.45,
        least: 140,
        label: copy.objectOrientationMap(
          ObjectOrientationPuzzle.size,
          puzzle.row + 1,
          puzzle.column + 1,
          headingName(copy, puzzle.facing),
          landmarks,
        ),
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: CellPiece(
              child: Builder(
                builder: (context) => CustomPaint(
                  painter: OrientationMapPainter(
                    puzzle,
                    Theme.of(context).colorScheme.copyWith(
                      primaryContainer: PlayTheme.of(context).face(run.round),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The directions as the traveller sees them, ahead at the top.
const _rose = [
  RelativeDirection.aheadLeft,
  RelativeDirection.ahead,
  RelativeDirection.aheadRight,
  RelativeDirection.left,
  null,
  RelativeDirection.right,
  RelativeDirection.behindLeft,
  RelativeDirection.behind,
  RelativeDirection.behindRight,
];

/// An arrow with its name.
class _Direction extends StatelessWidget {
  const _Direction(this.direction);

  final RelativeDirection direction;

  @override
  Widget build(BuildContext context) {
    final ink = IconTheme.of(context).color!;
    return Column(
      children: [
        Expanded(
          flex: 5,
          child: FittedBox(
            child: Transform.rotate(
              angle: direction.index * math.pi / 4,
              child: const Icon(Icons.arrow_upward_rounded),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: FigureText(
            directionName(AppLocalizations.of(context), direction),
            ink,
            size: 14,
          ),
        ),
      ],
    );
  }
}

class OrientationMapPainter extends CustomPainter {
  OrientationMapPainter(this.puzzle, this.colors);

  final ObjectOrientationPuzzle puzzle;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const count = ObjectOrientationPuzzle.size;
    final unit = size.width / count;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLow,
    );
    final line = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 1;
    for (var index = 0; index <= count; index++) {
      canvas.drawLine(
        Offset(index * unit, 0),
        Offset(index * unit, size.height),
        line,
      );
      canvas.drawLine(
        Offset(0, index * unit),
        Offset(size.width, index * unit),
        line,
      );
    }
    Offset centre(int row, int column) =>
        Offset((column + .5) * unit, (row + .5) * unit);
    for (final landmark in puzzle.landmarks) {
      final c = centre(landmark.row, landmark.column);
      final r = unit * .32;
      final paint = Paint()..color = landmarkColor(colors, landmark.shape);
      final path = landmarkPath(landmark.shape, c, r);
      canvas.drawPath(path, paint);
    }
    final here = centre(puzzle.row, puzzle.column);
    canvas.drawCircle(
      here,
      unit * .36,
      Paint()..color = colors.primaryContainer,
    );
    canvas.save();
    canvas.translate(here.dx, here.dy);
    canvas.rotate(puzzle.facing.index * math.pi / 4);
    final arrow = Path()
      ..addPolygon([
        Offset(0, -unit * .34),
        Offset(unit * .24, unit * .22),
        Offset(0, unit * .1),
        Offset(-unit * .24, unit * .22),
      ], true);
    canvas.drawPath(arrow, Paint()..color = colors.onPrimaryContainer);
    canvas.restore();
  }

  @override
  bool shouldRepaint(OrientationMapPainter oldDelegate) =>
      oldDelegate.puzzle != puzzle || oldDelegate.colors != colors;
}
