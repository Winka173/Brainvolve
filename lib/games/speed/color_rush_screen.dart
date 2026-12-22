import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/timed_choice_board.dart';
import 'color_rush_rules.dart';
import 'color_rush_session.dart';

class ColorRushScreen extends StatefulWidget {
  const ColorRushScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ColorRushStore store;

  @override
  State<ColorRushScreen> createState() => _ColorRushScreenState();
}

class _ColorRushScreenState extends State<ColorRushScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      ColorRushRun,
      ColorRushSession,
      ColorRushConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.colorRushTitle,
      introduction: copy.colorRushIntro,
      resultTitle: copy.colorRushResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = ColorRushTier.values[index];
        return copy.colorRushScope(
          tier.blocks,
          tier.items,
          tier.categories,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () =>
          ColorRushRun(ColorRushDeck.practice(), TimedChoiceMode.untimed),
      playRound: (context, run, act) => streamRound<ColorRushItem>(
        context,
        run,
        act,
        StreamArt(
          cue: (context, item) => CuePiece(
            child: FittedBox(
              child: RushToken(item.category, size: 112, tilt: item.tilt),
            ),
          ),
          describe: (item) =>
              copy.colorRushItem(categoryName(copy, item.category)),
          face: PlayTone.plain,
          option: (item, i) =>
              (look, ink) => TokenOption(
                RushCategory.values[i],
                label: categoryName(copy, RushCategory.values[i]),
                ink: ink,
              ),
          optionLabel: (item, i) => copy.colorRushOption(
            i + 1,
            categoryName(copy, RushCategory.values[i]),
          ),
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeColorRush,
        latest: store.latestColorRush,
        start: (seed, tier) => store.startColorRush(
          seed: seed,
          tier: ColorRushTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveColorRush(session, action, activeMs: elapsed),
        saveTime: store.saveColorRushTime,
        discard: store.discardColorRush,
      ),
    );
  }
}

String categoryName(AppLocalizations copy, RushCategory category) =>
    switch (category) {
      RushCategory.amberCircle => copy.colorRushAmberCircle,
      RushCategory.greenTriangle => copy.colorRushGreenTriangle,
      RushCategory.blueSquare => copy.colorRushBlueSquare,
      RushCategory.roseDiamond => copy.colorRushRoseDiamond,
    };

/// Fixed colours chosen to stay distinct for common colour-vision
/// differences, with the symbol carrying the same information.
const rushColors = {
  RushCategory.amberCircle: Color(0xFFE0A100),
  RushCategory.greenTriangle: Color(0xFF2E8B57),
  RushCategory.blueSquare: Color(0xFF2F6FD6),
  RushCategory.roseDiamond: Color(0xFFC2457A),
};

class RushToken extends StatelessWidget {
  const RushToken(
    this.category, {
    super.key,
    required this.size,
    this.tilt = 0,
    this.color,
  });

  final RushCategory category;
  final double size;
  final int tilt;

  /// Overrides the category colour when shape and colour vary separately.
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _TokenPainter(
        category,
        tilt,
        // Play pieces are bright in every theme, so their edges stay dark.
        PlayTheme.maybeOf(context) == null
            ? Theme.of(context).colorScheme.onSurface
            : PlayTone.onFace,
        color ?? rushColors[category]!,
      ),
    ),
  );
}

/// A token as an answer: the drawing fills the piece, its name under it.
class TokenOption extends StatelessWidget {
  const TokenOption(this.category, {super.key, required this.ink, this.label});

  final RushCategory category;
  final Color ink;
  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(5),
    child: Column(
      children: [
        Expanded(
          flex: 5,
          child: FittedBox(child: RushToken(category, size: 80)),
        ),
        if (label case final text?)
          Expanded(
            flex: 4,
            child: PieceText(
              text,
              color: ink,
              size: 18,
              pad: const EdgeInsets.symmetric(horizontal: 2),
            ),
          ),
      ],
    ),
  );
}

class _TokenPainter extends CustomPainter {
  _TokenPainter(this.category, this.tilt, this.edge, this.fill);

  final RushCategory category;
  final int tilt;
  final Color edge;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide * .42;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(tilt * math.pi / 180);
    final path = switch (category) {
      RushCategory.amberCircle =>
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
      RushCategory.greenTriangle =>
        Path()..addPolygon([
          Offset(0, -r),
          Offset(r * .95, r * .78),
          Offset(-r * .95, r * .78),
        ], true),
      RushCategory.blueSquare =>
        Path()..addRect(Rect.fromCircle(center: Offset.zero, radius: r * .82)),
      RushCategory.roseDiamond =>
        Path()..addPolygon([
          Offset(0, -r),
          Offset(r, 0),
          Offset(0, r),
          Offset(-r, 0),
        ], true),
    };
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, r * .06),
    );
  }

  @override
  bool shouldRepaint(_TokenPainter oldDelegate) =>
      oldDelegate.category != category ||
      oldDelegate.tilt != tilt ||
      oldDelegate.fill != fill ||
      oldDelegate.edge != edge;
}
