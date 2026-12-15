import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'more_or_less_rules.dart';
import 'more_or_less_session.dart';
import 'quick_choice.dart';
import 'quick_choice_board.dart';

class MoreOrLessScreen extends StatelessWidget {
  const MoreOrLessScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MoreOrLessStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MoreOrLessRun,
      MoreOrLessSession,
      MoreOrLessConflict
    >(
      initialSeed: initialSeed,
      title: copy.moreOrLessTitle,
      introduction: copy.moreOrLessIntro,
      resultTitle: copy.moreOrLessResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) =>
          copy.moreOrLessScope(MoreOrLessTier.values[index].rounds),
      practice: () => QuickChoiceRun(MoreOrLessDeck.practice().questions),
      buildBoard: (context, run, act) {
        final q = run.puzzle;
        final theme = Theme.of(context);
        Widget side(String text, int value) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                if (run.reviewing)
                  Text(
                    '= $value',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
              ],
            ),
          ),
        );
        return quickChoiceBoard(
          context,
          run,
          act,
          heading: copy.moreOrLessPrompt,
          prompt: Row(
            children: [
              side(q.options[0], q.data[0]),
              const SizedBox(width: 10),
              side(q.options[2], q.data[1]),
            ],
          ),
          optionLabel: (i, option) => switch (i) {
            MoreOrLessDeck.left => copy.moreOrLessLeft,
            MoreOrLessDeck.equal => copy.moreOrLessEqual,
            _ => copy.moreOrLessRight,
          },
        );
      },
      actions: (
        active: store.activeMoreOrLess,
        latest: store.latestMoreOrLess,
        start: (seed, tier) => store.startMoreOrLess(
          seed: seed,
          tier: MoreOrLessTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMoreOrLess(session, action, activeMs: elapsed),
        saveTime: store.saveMoreOrLessTime,
        discard: store.discardMoreOrLess,
      ),
    );
  }
}
