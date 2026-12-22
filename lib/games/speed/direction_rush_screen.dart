import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: (context, run, act) => streamRound<ArrowItem>(
        context,
        run,
        act,
        StreamArt(
          empty: const CuePiece.empty(aspect: 1.9),
          spatial: true,
          cue: (context, item) => CuePiece(
            aspect: 1.9,
            child: CustomPaint(
              size: Size.infinite,
              painter: _ArrowPainter(item),
            ),
          ),
          describe: (item) {
            final middle = copy.directionRushItem(
              directionName(copy, item.direction),
              placeName(copy, item.place),
            );
            final flanker = item.flanker;
            return flanker == null
                ? middle
                : '$middle ${copy.directionRushFlankers(directionName(copy, flanker))}';
          },
          option: (item, i) =>
              (look, ink) => ArrowMark(item.options[i].index, ink),
          optionLabel: (item, i) =>
              copy.colorRushOption(i + 1, directionName(copy, item.options[i])),
          keys: (item) => {
            for (final (i, option) in item.options.indexed) _keys[option]!: i,
          },
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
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

const _keys = {
  ArrowDirection.up: LogicalKeyboardKey.arrowUp,
  ArrowDirection.right: LogicalKeyboardKey.arrowRight,
  ArrowDirection.down: LogicalKeyboardKey.arrowDown,
  ArrowDirection.left: LogicalKeyboardKey.arrowLeft,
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
  const _ArrowPainter(this.item);

  final ArrowItem item;

  @override
  void paint(Canvas canvas, Size size) {
    final x = switch (item.place) {
      ArrowPlace.left => size.width * .3,
      ArrowPlace.centre => size.width * .5,
      ArrowPlace.right => size.width * .7,
    };
    final big = math.min(size.height * .8, size.width * .26);
    final centre = Offset(x, size.height / 2);
    if (item.flanker case final flanker?) {
      final step = math.min(big * .8, size.width * .135);
      for (final dx in [-2, -1, 1, 2]) {
        paintArrow(
          canvas,
          centre + Offset(dx * step, 0),
          flanker.index,
          step * .78,
          const Color(0xff6b7388),
        );
      }
      paintArrow(
        canvas,
        centre,
        item.direction.index,
        step * 1.1,
        PlayTone.onFace,
      );
    } else {
      paintArrow(canvas, centre, item.direction.index, big, PlayTone.onFace);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.item != item;
}
