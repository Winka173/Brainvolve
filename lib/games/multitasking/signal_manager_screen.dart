import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: (context, run, act) => streamRound<SignalItem>(
        context,
        run,
        act,
        title: (item) => copy.signalManagerPriority(
          item.priority.map((c) => categoryName(copy, c)).join(', '),
        ),
        StreamArt(
          empty: const _Slots(null),
          face: PlayTone.plain,
          pinned: (context, item) => _Priority(item.priority),
          cue: (context, item) => _Slots(item),
          describe: (item) => copy.signalManagerItem(
            [
              for (final s in item.slots)
                if (s != null) categoryName(copy, s),
            ].join(', '),
          ),
          option: (item, i) =>
              (look, ink) => TokenOption(RushCategory.values[i], ink: ink),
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

/// The order of importance as drawings, first to last.
class _Priority extends StatelessWidget {
  const _Priority(this.order);

  final List<RushCategory> order;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, category) in order.indexed) ...[
          if (i > 0)
            Icon(
              Icons.chevron_right_rounded,
              color: PlayTheme.of(context).ink,
              size: 26,
            ),
          Flexible(
            child: CuePiece(
              aspect: 1,
              most: 54,
              child: FittedBox(child: RushToken(category, size: 60)),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Three places for signals; those without one stay empty.
class _Slots extends StatelessWidget {
  const _Slots(this.item);

  final SignalItem? item;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      for (final signal in item?.slots ?? const [null, null, null])
        Expanded(
          child: signal == null
              ? const CuePiece.empty(aspect: .9)
              : CuePiece(
                  aspect: .9,
                  child: FittedBox(child: RushToken(signal, size: 80)),
                ),
        ),
    ],
  );
}
