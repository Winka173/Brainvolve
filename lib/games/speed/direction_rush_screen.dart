import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import 'direction_rush_rules.dart';
import 'direction_rush_session.dart';

class DirectionRushScreen extends StatefulWidget {
  const DirectionRushScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DirectionRushStore store;

  @override
  State<DirectionRushScreen> createState() => _DirectionRushScreenState();
}

class _DirectionRushScreenState extends State<DirectionRushScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      DirectionRushRun,
      DirectionRushSession,
      DirectionRushConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.directionRushTitle,
      introduction: copy.directionRushIntro,
      resultTitle: copy.directionRushResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = DirectionRushTier.values[index];
        return copy.directionRushScope(
          tier.blocks,
          tier.items,
          tier.directions,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => DirectionRushRun(
        DirectionRushDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      buildBoard: (context, run, act) => timedChoiceBoard<ArrowItem>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, ArrowItem item) => SizedBox(
            width: 300,
            height: 110,
            child: CustomPaint(
              painter: _ArrowPainter(item, Theme.of(context).colorScheme),
            ),
          ),
          describe: (BuildContext context, ArrowItem item) {
            final middle = copy.directionRushItem(
              directionName(copy, item.direction),
              placeName(copy, item.place),
            );
            final flanker = item.flanker;
            return flanker == null
                ? middle
                : '$middle ${copy.directionRushFlankers(directionName(copy, flanker))}';
          },
          option: (BuildContext context, ArrowItem item, int option) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_icons[item.options[option]]),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${option + 1}. ${directionName(copy, item.options[option])}',
                ),
              ),
            ],
          ),
          optionLabel: (BuildContext context, ArrowItem item, int option) =>
              copy.colorRushOption(
                option + 1,
                directionName(copy, item.options[option]),
              ),
        ),
      ),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeDirectionRush,
        latest: store.latestDirectionRush,
        start: (seed, tier) => store.startDirectionRush(
          seed: seed,
          tier: DirectionRushTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveDirectionRush(session, action, activeMs: elapsed),
        saveTime: store.saveDirectionRushTime,
        discard: store.discardDirectionRush,
      ),
    );
  }
}

const _icons = {
  ArrowDirection.up: Icons.arrow_upward,
  ArrowDirection.right: Icons.arrow_forward,
  ArrowDirection.down: Icons.arrow_downward,
  ArrowDirection.left: Icons.arrow_back,
};

String directionName(AppLocalizations copy, ArrowDirection direction) =>
    switch (direction) {
      ArrowDirection.up => copy.directionRushUp,
      ArrowDirection.right => copy.directionRushRight,
      ArrowDirection.down => copy.directionRushDown,
      ArrowDirection.left => copy.directionRushLeft,
    };

String placeName(AppLocalizations copy, ArrowPlace place) => switch (place) {
  ArrowPlace.left => copy.directionRushPlaceLeft,
  ArrowPlace.centre => copy.directionRushPlaceCentre,
  ArrowPlace.right => copy.directionRushPlaceRight,
};

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.item, this.colors);

  final ArrowItem item;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()..color = colors.surfaceContainerLow,
    );
    final x = switch (item.place) {
      ArrowPlace.left => size.width * .3,
      ArrowPlace.centre => size.width * .5,
      ArrowPlace.right => size.width * .7,
    };
    final centre = Offset(x, size.height / 2);
    final flanker = item.flanker;
    if (flanker != null) {
      for (final dx in [-2, -1, 1, 2]) {
        _arrow(
          canvas,
          centre + Offset(dx * 34.0, 0),
          flanker,
          24,
          colors.onSurfaceVariant,
        );
      }
    }
    _arrow(canvas, centre, item.direction, 40, colors.primary);
  }

  void _arrow(
    Canvas canvas,
    Offset at,
    ArrowDirection direction,
    double size,
    Color color,
  ) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(direction.index * math.pi / 2);
    final path = Path()
      ..addPolygon([
        Offset(0, -size * .5),
        Offset(size * .42, 0),
        Offset(size * .16, 0),
        Offset(size * .16, size * .5),
        Offset(-size * .16, size * .5),
        Offset(-size * .16, 0),
        Offset(-size * .42, 0),
      ], true);
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) =>
      oldDelegate.item != item || oldDelegate.colors != colors;
}
