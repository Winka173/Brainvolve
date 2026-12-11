import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) =>
          timedChoiceBoard<SwitchItem>(context, run, act, (
            stimulus: (BuildContext context, SwitchItem item) => _Cue(item),
            describe: (BuildContext context, SwitchItem item) =>
                copy.reflexSwitchItem(ruleName(copy, item.rule), item.number),
            option: (BuildContext context, SwitchItem item, int option) => Text(
              '${option + 1}. ${optionName(copy, option)}',
              textAlign: TextAlign.center,
            ),
            optionLabel: (BuildContext context, SwitchItem item, int option) =>
                copy.colorRushOption(option + 1, optionName(copy, option)),
          )),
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

/// The rule cue uses both a word and a frame shape, plus its own colour.
class _Cue extends StatelessWidget {
  const _Cue(this.item);

  final SwitchItem item;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final size = item.rule == SwitchRule.size;
    final tint = size ? colors.primary : colors.tertiary;
    return Column(
      children: [
        Text(
          ruleName(copy, item.rule).toUpperCase(),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: tint),
        ),
        const SizedBox(height: 6),
        Container(
          width: 110,
          height: 110,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: size ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: size ? BorderRadius.circular(10) : null,
            border: Border.all(color: tint, width: 5),
          ),
          child: Text(
            '${item.number}',
            style: Theme.of(context).textTheme.displayMedium,
          ),
        ),
      ],
    );
  }
}
