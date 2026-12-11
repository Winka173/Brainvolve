import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import '../speed/color_rush_screen.dart';
import 'memory_reaction_rules.dart';
import 'memory_reaction_session.dart';

class MemoryReactionScreen extends StatefulWidget {
  const MemoryReactionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MemoryReactionStore store;

  @override
  State<MemoryReactionScreen> createState() => _MemoryReactionScreenState();
}

class _MemoryReactionScreenState extends State<MemoryReactionScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      MemoryReactionRun,
      MemoryReactionSession,
      MemoryReactionConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.memoryReactionTitle,
      introduction: copy.memoryReactionIntro,
      resultTitle: copy.memoryReactionResult,
      resultSummary: (copy, run) {
        final react = run.tally(recall: false);
        final recall = run.tally(recall: true);
        return copy.memoryReactionSummary(
          react.correct,
          react.total,
          recall.correct,
          recall.total,
        );
      },
      tierDescription: (index) {
        final tier = MemoryReactionTier.values[index];
        return copy.memoryReactionScope(
          tier.blocks,
          tier.groups,
          tier.reactions,
          tier.reactMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => MemoryReactionRun(
        MemoryReactionDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      buildBoard: (context, run, act) => timedChoiceBoard<MemoryReactionItem>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, MemoryReactionItem item) =>
              _Cue(item),
          describe: (BuildContext context, MemoryReactionItem item) =>
              item.recall
              ? copy.memoryReactionRecall(item.lag!)
              : copy.memoryReactionReact(
                  item.arrow == 0
                      ? copy.directionRushLeft
                      : copy.directionRushRight,
                  categoryName(copy, item.symbol!),
                ),
          option: (BuildContext context, MemoryReactionItem item, int option) =>
              item.recall
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${option + 1}. '),
                    RushToken(RushCategory.values[option], size: 22),
                  ],
                )
              : Text(
                  '${option + 1}. ${option == 0 ? copy.directionRushLeft : copy.directionRushRight}',
                  textAlign: TextAlign.center,
                ),
          optionLabel:
              (BuildContext context, MemoryReactionItem item, int option) =>
                  copy.colorRushOption(
                    option + 1,
                    item.recall
                        ? categoryName(copy, RushCategory.values[option])
                        : option == 0
                        ? copy.directionRushLeft
                        : copy.directionRushRight,
                  ),
        ),
      ),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeMemoryReaction,
        latest: store.latestMemoryReaction,
        start: (seed, tier) => store.startMemoryReaction(
          seed: seed,
          tier: MemoryReactionTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveMemoryReaction(session, action, activeMs: elapsed),
        saveTime: store.saveMemoryReactionTime,
        discard: store.discardMemoryReaction,
      ),
    );
  }
}

/// A big arrow with its symbol to remember, or a recall question.
class _Cue extends StatelessWidget {
  const _Cue(this.item);

  final MemoryReactionItem item;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    if (item.recall) {
      return Column(
        children: [
          Icon(Icons.history, size: 48, color: colors.tertiary),
          const SizedBox(height: 6),
          Text(
            copy.memoryReactionRecall(item.lag!),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      );
    }
    return Column(
      children: [
        Icon(
          item.arrow == 0 ? Icons.arrow_back : Icons.arrow_forward,
          size: 72,
          color: colors.primary,
        ),
        const SizedBox(height: 6),
        RushToken(item.symbol!, size: 32),
      ],
    );
  }
}
