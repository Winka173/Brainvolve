import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import '../speed/color_rush_screen.dart';
import 'signal_manager_rules.dart';
import 'signal_manager_session.dart';

class SignalManagerScreen extends StatefulWidget {
  const SignalManagerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SignalManagerStore store;

  @override
  State<SignalManagerScreen> createState() => _SignalManagerScreenState();
}

class _SignalManagerScreenState extends State<SignalManagerScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SignalManagerRun,
      SignalManagerSession,
      SignalManagerConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.signalManagerTitle,
      introduction: copy.signalManagerIntro,
      resultTitle: copy.signalManagerResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = SignalManagerTier.values[index];
        return copy.signalManagerScope(
          tier.blocks,
          tier.items,
          tier.maxSignals,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => SignalManagerRun(
        SignalManagerDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      buildBoard: (context, run, act) => timedChoiceBoard<SignalItem>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, SignalItem item) => _Slots(item),
          describe: (BuildContext context, SignalItem item) =>
              copy.signalManagerItem(
                [
                  for (final s in item.slots)
                    if (s != null) categoryName(copy, s),
                ].join(', '),
              ),
          option: (BuildContext context, SignalItem item, int option) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${option + 1}. '),
              RushToken(RushCategory.values[option], size: 22),
            ],
          ),
          optionLabel: (BuildContext context, SignalItem item, int option) =>
              copy.colorRushOption(
                option + 1,
                categoryName(copy, RushCategory.values[option]),
              ),
        ),
        subtitle: run.reviewing
            ? null
            : copy.signalManagerPriority(
                run.problem.priority
                    .map((c) => categoryName(copy, c))
                    .join(', '),
              ),
      ),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeSignalManager,
        latest: store.latestSignalManager,
        start: (seed, tier) => store.startSignalManager(
          seed: seed,
          tier: SignalManagerTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSignalManager(session, action, activeMs: elapsed),
        saveTime: store.saveSignalManagerTime,
        discard: store.discardSignalManager,
      ),
    );
  }
}

/// Three signal lamps; empty lamps stay dark.
class _Slots extends StatelessWidget {
  const _Slots(this.item);

  final SignalItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final s in item.slots)
          Container(
            width: 76,
            height: 76,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              border: Border.all(color: colors.outline, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: s == null ? null : RushToken(s, size: 48),
          ),
      ],
    );
  }
}
