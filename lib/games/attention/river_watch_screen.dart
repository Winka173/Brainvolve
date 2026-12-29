import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../math/quick_choice.dart';
import 'river_watch_rules.dart';
import 'river_watch_session.dart';

const riverIcons = [
  Icons.set_meal_rounded,
  Icons.eco_rounded,
  Icons.sailing_rounded,
  Icons.pets_rounded,
  Icons.local_florist_rounded,
  Icons.water_drop_rounded,
  Icons.forest_rounded,
  Icons.cruelty_free_rounded,
  Icons.emoji_nature_rounded,
  Icons.bug_report_rounded,
  Icons.flutter_dash_rounded,
  Icons.spa_rounded,
];

String riverName(AppLocalizations copy, int kind) =>
    copy.riverWatchThings.split('|')[kind];

class RiverWatchScreen extends StatelessWidget {
  const RiverWatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RiverWatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RiverWatchRun,
      RiverWatchSession,
      RiverWatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.riverWatchTitle,
      introduction: copy.riverWatchIntro,
      resultTitle: copy.riverWatchResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = RiverWatchTier.values[index];
        return copy.riverWatchScope(tier.rounds, tier.kinds);
      },
      practice: () => QuickChoiceRun(RiverWatchDeck.practice().questions),
      playRound: _play,
      actions: (
        active: store.activeRiverWatch,
        latest: store.latestRiverWatch,
        start: (seed, tier) => store.startRiverWatch(
          seed: seed,
          tier: RiverWatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRiverWatch(session, action, activeMs: elapsed),
        saveTime: store.saveRiverWatchTime,
        discard: store.discardRiverWatch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  QuickChoiceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final kind = puzzle.data.first;
  String option(int index) => index == RiverWatchDeck.newOption
      ? copy.riverWatchNew
      : copy.riverWatchSeen;
  return pickRound(
    context,
    ask: PlayAsk(copy.riverWatchPrompt),
    right: PlayAsk(copy.quickChoiceRight),
    wrong: PlayAsk(copy.quickChoiceWrong),
    said: '${riverName(copy, kind)}: ${option(puzzle.answerIndex)}',
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: option,
      text: option,
      share: .56,
      stimulus: PlayStimulus(
        aspect: 1.1,
        least: 150,
        label: riverName(copy, kind),
        padding: EdgeInsets.zero,
        child: _River(riverIcons[kind], key: ValueKey('river-${run.round}')),
      ),
    ),
  );
}

/// Something floats in on the water and stays.
class _River extends StatelessWidget {
  const _River(this.thing, {super.key});

  final IconData thing;

  @override
  Widget build(BuildContext context) {
    final ink = PlayTheme.of(context).ink;
    final float = FractionallySizedBox(
      heightFactor: .5,
      child: FittedBox(child: Icon(thing, color: ink)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: CustomPaint(
        painter: _WaterPainter(ink.withValues(alpha: .16)),
        child: Center(
          child: Motion.still(context)
              ? float
              : TweenAnimationBuilder<double>(
                  tween: Tween(begin: -1, end: 0),
                  duration: Motion.of(context, MotionToken.spatial),
                  curve: MotionToken.spatial.curve,
                  builder: (context, t, child) => FractionalTranslation(
                    translation: Offset(t * 2, 0),
                    child: child,
                  ),
                  child: float,
                ),
        ),
      ),
    );
  }
}

/// Still waves, so nothing but the thing itself moves.
class _WaterPainter extends CustomPainter {
  const _WaterPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    const wave = 44.0;
    for (final (row, part) in const [.12, .3, .7, .88].indexed) {
      final y = size.height * part;
      final path = Path()..moveTo(-wave + row % 2 * wave / 2, y);
      for (var x = -wave; x < size.width + wave; x += wave) {
        path
          ..relativeQuadraticBezierTo(wave / 4, -7, wave / 2, 0)
          ..relativeQuadraticBezierTo(wave / 4, 7, wave / 2, 0);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_WaterPainter old) => old.color != color;
}
