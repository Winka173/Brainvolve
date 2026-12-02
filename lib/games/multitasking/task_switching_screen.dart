import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'task_switching_rules.dart';
import 'task_switching_session.dart';

class TaskSwitchingScreen extends StatelessWidget {
  const TaskSwitchingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TaskSwitchingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SwitchingRun,
      TaskSwitchingSession,
      TaskSwitchingConflict
    >(
      initialSeed: initialSeed,
      title: copy.taskSwitchingTitle,
      introduction: copy.taskSwitchingIntro,
      resultTitle: copy.taskSwitchingResult,
      resultSummary: (copy, run) => copy.taskSwitchingBreakdown(
        run.switchCorrect,
        run.switchTotal,
        run.repeatCorrect,
        run.repeatTotal,
      ),
      tierDescription: (index) {
        final tier = SwitchingTier.values[index];
        return copy.taskSwitchingScope(tier.rounds, tier.switches);
      },
      practice: () => SwitchingRun(const SwitchingDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeTaskSwitching,
        latest: store.latestTaskSwitching,
        start: (seed, tier) => store.startTaskSwitching(
          seed: seed,
          tier: SwitchingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTaskSwitching(session, action, activeMs: elapsed),
        saveTime: store.saveTaskSwitchingTime,
        discard: store.discardTaskSwitching,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SwitchingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final puzzle = run.puzzle;
  final parity = puzzle.rule == SwitchingRule.parity;
  final title = parity ? copy.taskSwitchingParity : copy.taskSwitchingMagnitude;
  final labels = parity
      ? [copy.taskSwitchingEven, copy.taskSwitchingOdd]
      : [copy.taskSwitchingLower, copy.taskSwitchingHigher];
  final Color panel = parity
      ? colors.primaryContainer
      : colors.tertiaryContainer;
  final Color ink = parity
      ? colors.onPrimaryContainer
      : colors.onTertiaryContainer;
  return [
    Semantics(
      liveRegion: true,
      label: copy.taskSwitchingCue(title, puzzle.number),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
        child: Column(
          children: [
            Icon(parity ? Icons.drag_handle : Icons.compare_arrows, color: ink),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(color: ink),
            ),
            const SizedBox(height: 8),
            Text(
              MaterialLocalizations.of(context).formatDecimal(puzzle.number),
              style: theme.textTheme.displayMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, label) in labels.indexed)
            SizedBox(
              width: constraints.maxWidth >= 320
                  ? (constraints.maxWidth - 8) / 2
                  : constraints.maxWidth,
              child: OutlinedButton(
                onPressed: act == null ? null : () => act(index.toString()),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  disabledBackgroundColor:
                      run.reviewing && index == puzzle.answerIndex
                      ? panel
                      : null,
                  disabledForegroundColor:
                      run.reviewing && index == puzzle.answerIndex ? ink : null,
                ),
                child: Text(label, textAlign: TextAlign.center),
              ),
            ),
        ],
      ),
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          run.correct
              ? copy.taskSwitchingRight(labels[puzzle.answerIndex])
              : copy.taskSwitchingWrong(
                  labels[run.selected!],
                  labels[puzzle.answerIndex],
                ),
        ),
      ),
    ],
  ];
}
