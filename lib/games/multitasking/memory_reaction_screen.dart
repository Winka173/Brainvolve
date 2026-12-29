import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: (context, run, act) => streamRound<MemoryReactionItem>(
        context,
        run,
        act,
        StreamArt(
          empty: const CuePiece.empty(aspect: 1.7),
          spatial: true,
          face: PlayTone.plain,
          cue: (context, item) => _Cue(item),
          describe: (item) => item.recall
              ? copy.memoryReactionRecall(item.lag!)
              : copy.memoryReactionReact(
                  item.arrow == 0
                      ? copy.directionRushLeft
                      : copy.directionRushRight,
                  categoryName(copy, item.symbol!),
                ),
          option: (item, i) =>
              (look, ink) => item.recall
              ? TokenOption(RushCategory.values[i], ink: ink)
              : ArrowMark(i == 0 ? 3 : 1, ink),
          optionLabel: (item, i) => copy.colorRushOption(
            i + 1,
            item.recall
                ? categoryName(copy, RushCategory.values[i])
                : i == 0
                ? copy.directionRushLeft
                : copy.directionRushRight,
          ),
          keys: (item) => item.recall
              ? const {}
              : {
                  LogicalKeyboardKey.arrowLeft: 0,
                  LogicalKeyboardKey.arrowRight: 1,
                },
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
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
    if (item.recall) {
      return CuePiece(
        aspect: 1.7,
        face: PlayTone.lit,
        child: PieceText(
          AppLocalizations.of(context).memoryReactionRecall(item.lag!),
          color: PlayTone.onFace,
          size: 30,
        ),
      );
    }
    return CuePiece(
      aspect: 1.7,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: ArrowMark(item.arrow == 0 ? 3 : 1, PlayTone.onFace),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(child: RushToken(item.symbol!, size: 60)),
            ),
          ),
        ],
      ),
    );
  }
}
