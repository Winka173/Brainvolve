import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => timedChoiceBoard<SplitItem>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, SplitItem item) => _Zones(item),
          describe: (BuildContext context, SplitItem item) =>
              copy.splitAttentionItem(
                categoryName(copy, item.left),
                categoryName(copy, item.right),
              ),
          option: (BuildContext context, SplitItem item, int option) => Text(
            '${option + 1}. ${answerName(copy, SplitAnswer.values[option])}',
            textAlign: TextAlign.center,
          ),
          optionLabel: (BuildContext context, SplitItem item, int option) =>
              copy.colorRushOption(
                option + 1,
                answerName(copy, SplitAnswer.values[option]),
              ),
        ),
        subtitle: run.reviewing
            ? null
            : copy.splitAttentionTargets(
                categoryName(copy, run.problem.leftTarget),
                categoryName(copy, run.problem.rightTarget),
              ),
      ),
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

/// Two framed zones side by side, each with its target shown small above.
class _Zones extends StatelessWidget {
  const _Zones(this.item);

  final SplitItem item;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    Widget zone(String name, RushCategory target, RushCategory shown) =>
        Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: colors.outline, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(name, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(copy.splitAttentionWatch),
                    RushToken(target, size: 18),
                  ],
                ),
                const SizedBox(height: 10),
                RushToken(shown, size: 64),
              ],
            ),
          ),
        );
    return Row(
      children: [
        zone(copy.splitAttentionLeft, item.leftTarget, item.left),
        zone(copy.splitAttentionRight, item.rightTarget, item.right),
      ],
    );
  }
}
