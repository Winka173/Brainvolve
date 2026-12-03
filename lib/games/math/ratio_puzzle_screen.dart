import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'buffered_number_input.dart';
import 'ratio_puzzle_rules.dart';
import 'ratio_puzzle_session.dart';

class RatioPuzzleScreen extends StatelessWidget {
  const RatioPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RatioPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RatioPuzzleRun,
      RatioPuzzleSession,
      RatioPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.ratioPuzzleTitle,
      introduction: copy.ratioPuzzleIntro,
      resultTitle: copy.ratioPuzzleResult,
      resultSummary: (copy, run) => copy.ratioPuzzleSummary(
        run.hits,
        run.roundCount,
        run.correctParts,
        run.gradedParts,
      ),
      tierDescription: (index) {
        final tier = RatioPuzzleTier.values[index];
        return copy.ratioPuzzleScope(tier.rounds, tier.forms);
      },
      practice: () => RatioPuzzleRun(const RatioPuzzleDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeRatioPuzzle,
        latest: store.latestRatioPuzzle,
        start: (seed, tier) => store.startRatioPuzzle(
          seed: seed,
          tier: RatioPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRatioPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveRatioPuzzleTime,
        discard: store.discardRatioPuzzle,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  RatioPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.board;
  return [
    ChoiceHeading(switch (puzzle.form) {
      RatioPuzzleForm.equivalent => copy.ratioPuzzleEquivalent,
      RatioPuzzleForm.split => copy.ratioPuzzleSplit,
      RatioPuzzleForm.mapDistance => copy.ratioPuzzleMapDistance,
      RatioPuzzleForm.mapLength => copy.ratioPuzzleMapLength,
    }),
    const SizedBox(height: 8),
    _Clues(puzzle),
    const SizedBox(height: 10),
    if (run.reviewing) ...[
      Text(switch (puzzle.form) {
        RatioPuzzleForm.equivalent => copy.ratioPuzzleMultiplier(
          puzzle.multiplier.toString(),
        ),
        RatioPuzzleForm.split => copy.ratioPuzzleShareUnit(
          puzzle.multiplier.toString(),
        ),
        RatioPuzzleForm.mapDistance => copy.ratioPuzzleToMeters(
          puzzle.multiplier.toString(),
        ),
        RatioPuzzleForm.mapLength => copy.ratioPuzzleToCentimeters(
          puzzle.multiplier.toString(),
        ),
      }),
      const SizedBox(height: 5),
      for (final (index, value) in puzzle.answers.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Text(
            copy.ratioPuzzleAnswer(
              _field(copy, puzzle.form, index),
              value.toString(),
              run.written(index),
            ),
          ),
        ),
    ] else
      _Entry(run: run, act: act),
  ];
}

String _field(AppLocalizations copy, RatioPuzzleForm form, int index) =>
    switch (form) {
      RatioPuzzleForm.equivalent => copy.ratioPuzzleMissing,
      RatioPuzzleForm.split =>
        index == 0 ? copy.ratioPuzzleFirstShare : copy.ratioPuzzleSecondShare,
      RatioPuzzleForm.mapDistance => copy.ratioPuzzleMeters,
      RatioPuzzleForm.mapLength => copy.ratioPuzzleCentimeters,
    };

class _Clues extends StatelessWidget {
  const _Clues(this.puzzle);
  final RatioPuzzleBoard puzzle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final copy = AppLocalizations.of(context);
    final colors = theme.colorScheme;
    final (first, second, given) = (puzzle.first, puzzle.second, puzzle.given);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (puzzle.form == RatioPuzzleForm.equivalent) ...[
              Text(
                copy.ratioPuzzleBaseRatio(first, second),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                copy.ratioPuzzleMissingRatio(given),
                style: theme.textTheme.titleMedium,
              ),
            ] else if (puzzle.form == RatioPuzzleForm.split) ...[
              Text(
                copy.ratioPuzzleBaseRatio(first, second),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                copy.ratioPuzzleTotal(given),
                style: theme.textTheme.titleMedium,
              ),
            ] else ...[
              Text(
                copy.ratioPuzzleMapScale(first, second),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                puzzle.form == RatioPuzzleForm.mapDistance
                    ? copy.ratioPuzzleGivenMap(given)
                    : copy.ratioPuzzleGivenReal(given),
              ),
            ],
            if (puzzle.form == RatioPuzzleForm.equivalent ||
                puzzle.form == RatioPuzzleForm.split) ...[
              const SizedBox(height: 10),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Row(
                    children: [
                      Expanded(
                        flex: first,
                        child: ColoredBox(
                          color: colors.primary,
                          child: const SizedBox(height: 11),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: second,
                        child: ColoredBox(
                          color: colors.tertiary,
                          child: const SizedBox(height: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.run, required this.act});
  final RatioPuzzleRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) => BufferedNumberInput(
    run: run,
    send: act,
    builder: (context, queue) {
      final copy = AppLocalizations.of(context);
      final colors = Theme.of(context).colorScheme;
      VoidCallback? press(String action) =>
          act != null && run.canApply(action) ? () => queue(action) : null;
      final check = press(RatioPuzzleRun.checkAction);
      return CallbackShortcuts(
        bindings: {
          ...digitBindings(queue),
          const SingleActivator(LogicalKeyboardKey.slash): () =>
              queue(RatioPuzzleRun.slashAction),
          const SingleActivator(LogicalKeyboardKey.numpadDivide): () =>
              queue(RatioPuzzleRun.slashAction),
          const SingleActivator(LogicalKeyboardKey.backspace): () =>
              queue(RatioPuzzleRun.eraseAction),
          const SingleActivator(LogicalKeyboardKey.delete): () =>
              queue(RatioPuzzleRun.clearAction),
          const SingleActivator(LogicalKeyboardKey.enter): ?check,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): ?check,
        },
        child: Focus(
          autofocus: true,
          child: Builder(
            builder: (fieldContext) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < run.responseCount; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: OutlinedButton(
                      onPressed: act == null
                          ? null
                          : () {
                              Focus.of(fieldContext).requestFocus();
                              if (index != run.active) {
                                queue(RatioPuzzleRun.selectAction(index));
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: index == run.active
                            ? colors.secondaryContainer
                            : null,
                        foregroundColor: index == run.active
                            ? colors.onSecondaryContainer
                            : null,
                      ),
                      child: Text(
                        copy.ratioPuzzleDraft(
                          _field(copy, run.board.form, index),
                          run.written(index).isEmpty
                              ? copy.ratioPuzzleBlank
                              : run.written(index),
                        ),
                      ),
                    ),
                  ),
                Text(copy.ratioPuzzleInputHint),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (var digit = 0; digit < 10; digit++)
                      _EntryKey(label: '$digit', onPressed: press('$digit')),
                    _EntryKey(
                      label: '/',
                      accessibleName: copy.ratioPuzzleSlash,
                      onPressed: press(RatioPuzzleRun.slashAction),
                    ),
                    OutlinedButton(
                      onPressed: press(RatioPuzzleRun.eraseAction),
                      child: Semantics(
                        label: copy.missingNumberDelete,
                        excludeSemantics: true,
                        child: const Icon(Icons.backspace_outlined),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: check,
                  child: Text(copy.ratioPuzzleCheck),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _EntryKey extends StatelessWidget {
  const _EntryKey({
    required this.label,
    required this.onPressed,
    this.accessibleName,
  });
  final String label;
  final String? accessibleName;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(47, 46),
      padding: const EdgeInsets.all(6),
    ),
    child: accessibleName == null
        ? Text(label)
        : Semantics(
            label: accessibleName,
            excludeSemantics: true,
            child: Text(label),
          ),
  );
}
