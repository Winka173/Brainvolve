import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_choice_board.dart';
import '../spatial/shape_transformation_screen.dart';
import 'symbol_sprint_rules.dart';
import 'symbol_sprint_session.dart';

class SymbolSprintScreen extends StatefulWidget {
  const SymbolSprintScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymbolSprintStore store;

  @override
  State<SymbolSprintScreen> createState() => _SymbolSprintScreenState();
}

class _SymbolSprintScreenState extends State<SymbolSprintScreen> {
  var _mode = TimedChoiceMode.untimed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SymbolSprintRun,
      SymbolSprintSession,
      SymbolSprintConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.symbolSprintTitle,
      introduction: copy.symbolSprintIntro,
      resultTitle: copy.symbolSprintResult,
      resultSummary: (copy, run) => copy.colorRushSummary(
        run.correctCount,
        run.questionCount,
        run.wrong,
        run.timeouts,
      ),
      tierDescription: (index) {
        final tier = SymbolSprintTier.values[index];
        return copy.symbolSprintScope(
          tier.blocks,
          tier.items,
          tier.targets,
          tier.windowMs / 1000,
        );
      },
      setupExtra: (context, locked) => TimedChoicePace(
        mode: _mode,
        locked: locked,
        onChanged: (mode) => setState(() => _mode = mode),
      ),
      practice: () =>
          SymbolSprintRun(SymbolSprintDeck.practice(), TimedChoiceMode.untimed),
      buildBoard: (context, run, act) {
        final colors = Theme.of(context).colorScheme;
        final targets = run.problem.targets;
        return timedChoiceBoard<SymbolItem>(
          context,
          run,
          act,
          (
            stimulus: (BuildContext context, SymbolItem item) =>
                GridShapeView(item.symbol, colors.secondary, 128),
            describe: (BuildContext context, SymbolItem item) =>
                copy.symbolSprintItem(shapeRows(item.symbol)),
            option: (BuildContext context, SymbolItem item, int option) => Text(
              '${option + 1}. ${option == 0 ? copy.symbolSprintMatch : copy.symbolSprintNoMatch}',
              textAlign: TextAlign.center,
            ),
            optionLabel: (BuildContext context, SymbolItem item, int option) =>
                copy.colorRushOption(
                  option + 1,
                  option == 0
                      ? copy.symbolSprintMatch
                      : copy.symbolSprintNoMatch,
                ),
          ),
          header: Semantics(
            container: true,
            label: copy.symbolSprintTargets(targets.map(shapeRows).join(' / ')),
            excludeSemantics: true,
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(copy.symbolSprintTargetTitle),
                for (final target in targets)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: colors.primary, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: GridShapeView(target, colors.primary, 56),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      advanceLabel: (copy, _) => copy.timedChoiceNext,
      showRoundProgress: false,
      actions: (
        active: store.activeSymbolSprint,
        latest: store.latestSymbolSprint,
        start: (seed, tier) => store.startSymbolSprint(
          seed: seed,
          tier: SymbolSprintTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSymbolSprint(session, action, activeMs: elapsed),
        saveTime: store.saveSymbolSprintTime,
        discard: store.discardSymbolSprint,
      ),
    );
  }
}
