import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../math/quick_choice.dart';
import '../math/quick_choice_board.dart';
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
      buildBoard: (context, run, act) {
        final kind = run.puzzle.data.first;
        final scheme = Theme.of(context).colorScheme;
        final thing = Icon(riverIcons[kind], size: 64, color: scheme.onPrimary);
        return quickChoiceBoard(
          context,
          run,
          act,
          heading: copy.riverWatchPrompt,
          prompt: Semantics(
            label: riverName(copy, kind),
            excludeSemantics: true,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff38bdf8), Color(0xff0369a1)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: Motion.still(context)
                  ? thing
                  : TweenAnimationBuilder<double>(
                      key: ValueKey('river-${run.round}'),
                      tween: Tween(begin: -1, end: 0),
                      duration: Motion.of(context, MotionToken.spatial),
                      curve: MotionToken.spatial.curve,
                      builder: (context, t, child) => FractionalTranslation(
                        translation: Offset(t * 2, 0),
                        child: child,
                      ),
                      child: thing,
                    ),
            ),
          ),
          optionLabel: (i, option) => i == RiverWatchDeck.newOption
              ? copy.riverWatchNew
              : copy.riverWatchSeen,
        );
      },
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
