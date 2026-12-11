import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import 'dual_arithmetic_rules.dart';
import 'dual_arithmetic_session.dart';

class DualArithmeticScreen extends StatefulWidget {
  const DualArithmeticScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DualArithmeticStore store;

  @override
  State<DualArithmeticScreen> createState() => _DualArithmeticScreenState();
}

class _DualArithmeticScreenState extends State<DualArithmeticScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      DualArithmeticRun,
      DualArithmeticSession,
      DualArithmeticConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.dualArithmeticTitle,
      introduction: copy.dualArithmeticIntro,
      resultTitle: copy.dualArithmeticResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = DualArithmeticTier.values[index];
        return copy.dualArithmeticScope(
          tier.blocks,
          tier.items,
          tier.interleave
              ? copy.dualArithmeticMixed
              : copy.dualArithmeticAlternate,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () => DualArithmeticRun(
        DualArithmeticDeck.practice(),
        TimedChoiceMode.untimed,
      ),
      buildBoard: (context, run, act) => timedChoiceBoard<ArithmeticItem>(
        context,
        run,
        act,
        (
          stimulus: (BuildContext context, ArithmeticItem item) => _Step(item),
          describe: (BuildContext context, ArithmeticItem item) => copy
              .dualArithmeticItem(streamName(item.stream), signed(item.change)),
          option: (BuildContext context, ArithmeticItem item, int option) =>
              Text(
                '${option + 1}. ${item.choices[option]}',
                textAlign: TextAlign.center,
              ),
          optionLabel:
              (BuildContext context, ArithmeticItem item, int option) =>
                  copy.colorRushOption(option + 1, '${item.choices[option]}'),
        ),
        subtitle: run.reviewing
            ? null
            : copy.dualArithmeticStarts(
                run.problem.starts.$1,
                run.problem.starts.$2,
              ),
      ),
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeDualArithmetic,
        latest: store.latestDualArithmetic,
        start: (seed, tier) => store.startDualArithmetic(
          seed: seed,
          tier: DualArithmeticTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveDualArithmetic(session, action, activeMs: elapsed),
        saveTime: store.saveDualArithmeticTime,
        discard: store.discardDualArithmetic,
      ),
    );
  }
}

String streamName(int stream) => stream == 0 ? 'A' : 'B';
String signed(int change) => change > 0 ? '+$change' : '$change';

/// The stream's letter in its own frame shape, with the change beneath.
class _Step extends StatelessWidget {
  const _Step(this.item);

  final ArithmeticItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final a = item.stream == 0;
    final tint = a ? colors.primary : colors.tertiary;
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: a ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: a ? null : BorderRadius.circular(10),
            border: Border.all(color: tint, width: 5),
          ),
          child: Text(
            streamName(item.stream),
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(color: tint),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          signed(item.change),
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ],
    );
  }
}
