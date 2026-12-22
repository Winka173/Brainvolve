import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/timed_choice_board.dart';
import 'reflex_switch_rules.dart';
import 'reflex_switch_session.dart';

class ReflexSwitchScreen extends StatefulWidget {
  const ReflexSwitchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReflexSwitchStore store;

  @override
  State<ReflexSwitchScreen> createState() => _ReflexSwitchScreenState();
}

class _ReflexSwitchScreenState extends State<ReflexSwitchScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      ReflexSwitchRun,
      ReflexSwitchSession,
      ReflexSwitchConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.reflexSwitchTitle,
      introduction: copy.reflexSwitchIntro,
      resultTitle: copy.reflexSwitchResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = ReflexSwitchTier.values[index];
        return copy.reflexSwitchScope(
          tier.blocks,
          tier.items,
          tier.switches,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () =>
          ReflexSwitchRun(ReflexSwitchDeck.practice(), TimedChoiceMode.untimed),
      playRound: (context, run, act) => streamRound<SwitchItem>(
        context,
        run,
        act,
        StreamArt(
          empty: const CuePiece.empty(aspect: 1),
          cue: (context, item) => _Cue(item),
          describe: (item) =>
              copy.reflexSwitchItem(ruleName(copy, item.rule), item.number),
          option: (item, i) =>
              (look, ink) => PieceText(optionName(copy, i), color: ink),
          optionLabel: (item, i) =>
              copy.colorRushOption(i + 1, optionName(copy, i)),
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeReflexSwitch,
        latest: store.latestReflexSwitch,
        start: (seed, tier) => store.startReflexSwitch(
          seed: seed,
          tier: ReflexSwitchTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveReflexSwitch(session, action, activeMs: elapsed),
        saveTime: store.saveReflexSwitchTime,
        discard: store.discardReflexSwitch,
      ),
    );
  }
}

String ruleName(AppLocalizations copy, SwitchRule rule) => switch (rule) {
  SwitchRule.size => copy.reflexSwitchSize,
  SwitchRule.parity => copy.reflexSwitchParity,
};

String optionName(AppLocalizations copy, int option) =>
    option == 0 ? copy.reflexSwitchFirst : copy.reflexSwitchSecond;

/// The rule is told by a word and by the outline round the number: a square
/// for size, a circle for parity.
class _Cue extends StatelessWidget {
  const _Cue(this.item);

  final SwitchItem item;

  @override
  Widget build(BuildContext context) => CuePiece(
    aspect: 1,
    child: Column(
      children: [
        Expanded(
          flex: 2,
          child: PieceText(
            ruleName(AppLocalizations.of(context), item.rule),
            color: PlayTone.onFace,
            size: 28,
          ),
        ),
        Expanded(
          flex: 5,
          child: CueRing(
            round: item.rule != SwitchRule.size,
            child: PieceText(
              '${item.number}',
              color: PlayTone.onFace,
              size: 72,
            ),
          ),
        ),
      ],
    ),
  );
}
