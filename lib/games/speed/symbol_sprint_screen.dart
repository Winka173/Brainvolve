import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: (context, run, act) => streamRound<SymbolItem>(
        context,
        run,
        act,
        title: (_) => copy.symbolSprintTargetTitle,
        StreamArt(
          pinned: (context, item) => Semantics(
            container: true,
            label: copy.symbolSprintTargets(
              item.targets.map(shapeRows).join(' / '),
            ),
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 12,
              children: [
                for (final target in item.targets)
                  Flexible(
                    child: CuePiece(
                      aspect: 1,
                      face: PlayTone.lit,
                      child: FittedBox(
                        child: GridShapeView(target, PlayTone.onFace, 56),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          cue: (context, item) => CuePiece(
            child: FittedBox(
              child: GridShapeView(item.symbol, PlayTone.onFace, 128),
            ),
          ),
          describe: (item) => copy.symbolSprintItem(shapeRows(item.symbol)),
          option: (item, i) =>
              (look, ink) => PieceText(
                i == 0 ? copy.symbolSprintMatch : copy.symbolSprintNoMatch,
                color: ink,
              ),
          optionLabel: (item, i) => copy.colorRushOption(
            i + 1,
            i == 0 ? copy.symbolSprintMatch : copy.symbolSprintNoMatch,
          ),
        ),
      ),
      itemMarks: (run) => streamMarks(run.responses),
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
