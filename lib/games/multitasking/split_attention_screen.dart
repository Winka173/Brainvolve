import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/timed_choice_board.dart';
import '../speed/color_rush_screen.dart';
import 'split_attention_rules.dart';
import 'split_attention_session.dart';

class SplitAttentionScreen extends StatefulWidget {
  const SplitAttentionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SplitAttentionStore store;

  @override
  State<SplitAttentionScreen> createState() => _SplitAttentionScreenState();
}

class _SplitAttentionScreenState extends State<SplitAttentionScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SplitAttentionRun,
      SplitAttentionSession,
      SplitAttentionConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.splitAttentionTitle,
      introduction: copy.splitAttentionIntro,
      resultTitle: copy.splitAttentionResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = SplitAttentionTier.values[index];
        return copy.splitAttentionScope(
          tier.blocks,
          tier.items,
          tier.both ? 4 : 3,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => SplitAttentionRun(
        SplitAttentionDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      playRound: (context, run, act) => streamRound<SplitItem>(
        context,
        run,
        act,
        title: (item) => copy.splitAttentionTargets(
          categoryName(copy, item.leftTarget),
          categoryName(copy, item.rightTarget),
        ),
        StreamArt(
          spatial: true,
          cue: (context, item) => _Zones(item),
          describe: (item) => copy.splitAttentionItem(
            categoryName(copy, item.left),
            categoryName(copy, item.right),
          ),
          option: (item, i) =>
              (look, ink) => PieceText(
                answerName(copy, SplitAnswer.values[i]),
                color: ink,
              ),
          optionLabel: (item, i) => copy.colorRushOption(
            i + 1,
            answerName(copy, SplitAnswer.values[i]),
          ),
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeSplitAttention,
        latest: store.latestSplitAttention,
        start: (seed, tier) => store.startSplitAttention(
          seed: seed,
          tier: SplitAttentionTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSplitAttention(session, action, activeMs: elapsed),
        saveTime: store.saveSplitAttentionTime,
        discard: store.discardSplitAttention,
      ),
    );
  }
}

String answerName(AppLocalizations copy, SplitAnswer answer) =>
    switch (answer) {
      SplitAnswer.left => copy.splitAttentionLeft,
      SplitAnswer.right => copy.splitAttentionRight,
      SplitAnswer.neither => copy.splitAttentionNeither,
      SplitAnswer.both => copy.splitAttentionBoth,
    };

/// Two pieces side by side, each under its small target. Left is left in
/// every language.
class _Zones extends StatelessWidget {
  const _Zones(this.item);

  final SplitItem item;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    Widget zone(RushCategory target, RushCategory shown) => Expanded(
      child: Column(
        spacing: 8,
        children: [
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Flexible(
                  child: PieceText(
                    copy.splitAttentionWatch,
                    color: PlayTheme.of(context).ink,
                    size: 17,
                    pad: EdgeInsets.zero,
                  ),
                ),
                AspectRatio(
                  aspectRatio: 1,
                  child: CuePiece(
                    aspect: 1,
                    child: FittedBox(child: RushToken(target, size: 40)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 7,
            child: CuePiece(
              aspect: .95,
              child: FittedBox(child: RushToken(shown, size: 96)),
            ),
          ),
        ],
      ),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        spacing: 14,
        children: [
          zone(item.leftTarget, item.left),
          zone(item.rightTarget, item.right),
        ],
      ),
    );
  }
}
