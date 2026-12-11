import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'object_orientation_rules.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _OrientationBoard(run, submit),
        ),
      ],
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

String shapeName(AppLocalizations copy, LandmarkShape shape) => switch (shape) {
  LandmarkShape.star => copy.objectOrientationStar,
  LandmarkShape.circle => copy.objectOrientationCircle,
  LandmarkShape.square => copy.objectOrientationSquare,
  LandmarkShape.triangle => copy.objectOrientationTriangle,
  LandmarkShape.diamond => copy.objectOrientationDiamond,
};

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

class _OrientationBoard extends StatelessWidget {
  const _OrientationBoard(this.run, this.submit);

  final ObjectOrientationRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.objectOrientationPrompt(target)
              : run.correct
              ? copy.objectOrientationCorrect
              : copy.objectOrientationIncorrect,
        ),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Semantics(
              container: true,
              image: true,
              label: copy.objectOrientationMap(
                ObjectOrientationPuzzle.size,
                puzzle.row + 1,
                puzzle.column + 1,
                headingName(copy, puzzle.facing),
                landmarks,
              ),
              excludeSemantics: true,
              child: AspectRatio(
                aspectRatio: 1,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: OrientationMapPainter(puzzle, colors),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(copy.objectOrientationFacing(headingName(copy, puzzle.facing))),
        if (turns.isNotEmpty) Text(copy.objectOrientationTurns(turns)),
        const SizedBox(height: 10),
        _Rose(run: run, submit: submit),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(
            copy.objectOrientationAnswer(
              target,
              directionName(copy, puzzle.answer),
            ),
          ),
        ],
      ],
    );
  }
}

class _Rose extends StatelessWidget {
  const _Rose({required this.run, required this.submit});

  final ObjectOrientationRun run;
  final ValueChanged<String> submit;

  static const _layout = [
    [
      RelativeDirection.aheadLeft,
      RelativeDirection.ahead,
      RelativeDirection.aheadRight,
    ],
    [RelativeDirection.left, null, RelativeDirection.right],
    [
      RelativeDirection.behindLeft,
      RelativeDirection.behind,
      RelativeDirection.behindRight,
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final options = run.puzzle.options;
    Widget slot(RelativeDirection? direction) {
      if (direction == null) {
        return Icon(Icons.navigation, color: colors.primary, size: 30);
      }
      final index = options.indexOf(direction);
      if (index < 0) return const SizedBox.shrink();
      final action = ObjectOrientationRun.answerAction(index);
      final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
      final isWrong = run.reviewing && index == run.selected && !isAnswer;
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          backgroundColor: isAnswer
              ? colors.primaryContainer
              : isWrong
              ? colors.errorContainer
              : null,
        ),
        onPressed: run.canApply(action) ? () => submit(action) : null,
        child: Text(
          directionName(copy, direction),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            for (final row in _layout)
              TableRow(
                children: [
                  for (final direction in row)
                    Padding(
                      padding: const EdgeInsets.all(3),
                      child: direction == null
                          ? Center(child: slot(direction))
                          : SizedBox(
                              width: double.infinity,
                              child: slot(direction),
                            ),
                    ),
                ],
              ),
          ],
        ),
      ),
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
    final palette = [
      colors.tertiary,
      colors.secondary,
      colors.error,
      colors.primary,
      colors.onSurfaceVariant,
    ];
    for (final landmark in puzzle.landmarks) {
      final c = centre(landmark.row, landmark.column);
      final r = unit * .32;
      final paint = Paint()..color = palette[landmark.shape.index];
      final path = switch (landmark.shape) {
        LandmarkShape.circle =>
          Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        LandmarkShape.square =>
          Path()..addRect(
            Rect.fromCenter(center: c, width: r * 1.7, height: r * 1.7),
          ),
        LandmarkShape.triangle =>
          Path()..addPolygon([
            c + Offset(0, -r),
            c + Offset(r * .95, r * .75),
            c + Offset(-r * .95, r * .75),
          ], true),
        LandmarkShape.diamond =>
          Path()..addPolygon([
            c + Offset(0, -r),
            c + Offset(r, 0),
            c + Offset(0, r),
            c + Offset(-r, 0),
          ], true),
        LandmarkShape.star =>
          Path()..addPolygon([
            for (var point = 0; point < 10; point++)
              c +
                  Offset.fromDirection(
                    -math.pi / 2 + point * math.pi / 5,
                    point.isEven ? r * 1.1 : r * .45,
                  ),
          ], true),
      };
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
