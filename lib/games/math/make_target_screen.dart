import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'make_target_rules.dart';
import 'make_target_session.dart';
import 'quick_choice.dart';
import 'quick_choice_board.dart';

class MakeTargetScreen extends StatelessWidget {
  const MakeTargetScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MakeTargetStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MakeTargetRun,
      MakeTargetSession,
      MakeTargetConflict
    >(
      initialSeed: initialSeed,
      title: copy.makeTargetTitle,
      introduction: copy.makeTargetIntro,
      resultTitle: copy.makeTargetResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MakeTargetTier.values[index];
        return copy.makeTargetScope(tier.rounds, tier.target);
      },
      practice: () => QuickChoiceRun(MakeTargetDeck.practice().questions),
      buildBoard: (context, run, act) {
        final q = run.puzzle;
        final theme = Theme.of(context);
        return quickChoiceBoard(
          context,
          run,
          act,
          heading: copy.makeTargetPrompt(q.data[0]),
          prompt: Semantics(
            label: copy.makeTargetNumbers(q.data.skip(1).take(4).join(', ')),
            excludeSemantics: true,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              children: [
                for (final n in q.data.skip(1).take(4))
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '$n',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          optionLabel: (i, option) =>
              run.reviewing ? '$option = ${q.data[5 + i]}' : option,
        );
      },
      actions: (
        active: store.activeMakeTarget,
        latest: store.latestMakeTarget,
        start: (seed, tier) => store.startMakeTarget(
          seed: seed,
          tier: MakeTargetTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMakeTarget(session, action, activeMs: elapsed),
        saveTime: store.saveMakeTargetTime,
        discard: store.discardMakeTarget,
      ),
    );
  }
}
