import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'focus_shift_rules.dart';
import 'focus_shift_session.dart';

class FocusShiftScreen extends StatelessWidget {
  const FocusShiftScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FocusShiftStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FocusShiftRun,
      FocusShiftSession,
      FocusShiftConflict
    >(
      initialSeed: initialSeed,
      title: copy.focusShiftTitle,
      introduction: copy.focusShiftIntro,
      resultTitle: copy.focusShiftResult,
      resultSummary: (copy, run) => copy.focusShiftBreakdown(
        run.switchedCorrect,
        run.switchedTotal,
        run.steadyCorrect,
        run.steadyTotal,
      ),
      tierDescription: (index) {
        final tier = FocusShiftTier.values[index];
        return copy.focusShiftScope(tier.rounds, tier.rules, tier.switches);
      },
      practice: () => FocusShiftRun(FocusShiftDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeFocusShift,
        latest: store.latestFocusShift,
        start: (seed, tier) => store.startFocusShift(
          seed: seed,
          tier: FocusShiftTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFocusShift(session, action, activeMs: elapsed),
        saveTime: store.saveFocusShiftTime,
        discard: store.discardFocusShift,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  FocusShiftRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final trial = run.puzzle;
  final rule = trial.current;
  final previous = trial.old;
  return [
    ChoiceHeading(
      copy.focusShiftMatch(_rule(copy, rule.rule), _value(copy, rule)),
    ),
    const SizedBox(height: 6),
    if (trial.switched)
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          color: colors.tertiaryContainer,
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.swap_horiz_rounded,
                  size: 20,
                  color: colors.onTertiaryContainer,
                ),
              ),
              Text(
                copy.focusShiftChanged,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    const SizedBox(height: 10),
    LayoutBuilder(
      builder: (context, size) {
        const gap = 7.0;
        final count = size.maxWidth < 370 ? 2 : 3;
        final width = (size.maxWidth - ((count - 1) * gap)) ~/ count;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (index, card) in trial.cards.indexed)
              SizedBox(
                width: width.toDouble(),
                child: _ShiftCard(
                  index: index,
                  card: card,
                  picked: run.selected == index,
                  matches: run.reviewing ? trial.answerIndex == index : null,
                  pick: act == null ? null : () => act(index.toRadixString(20)),
                ),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 11),
      Text(
        copy.focusShiftAnswer(trial.answerIndex + 1),
        style: theme.textTheme.titleMedium,
      ),
      if (!run.correct &&
          previous != null &&
          trial.switched &&
          FocusShiftTrial.matches(trial.cards[run.selected!], previous))
        Text(
          copy.focusShiftOldMatch(
            _rule(copy, previous.rule),
            _value(copy, previous),
          ),
        ),
    ],
  ];
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({
    required this.index,
    required this.card,
    required this.picked,
    required this.matches,
    required this.pick,
  });

  final int index;
  final FocusShiftCard card;
  final bool picked;
  final bool? matches;
  final VoidCallback? pick;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = copy.focusShiftCard(index + 1);
    final detail = copy.focusShiftAttributes(
      matrixShapeName(copy, card.shape),
      matrixTextureName(copy, card.texture),
      card.quantity,
      _frame(copy, card.frame),
    );
    final match = matches;
    final status = match == null
        ? null
        : match
        ? picked
              ? copy.focusShiftCorrectPicked
              : copy.focusShiftCorrect
        : picked
        ? copy.focusShiftIncorrect
        : null;
    final fill = match == true
        ? colors.primaryContainer
        : picked
        ? colors.errorContainer
        : colors.surfaceContainerLow;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: theme.textTheme.labelMedium),
          const SizedBox(height: 5),
          _ShapeBadge(card),
          const SizedBox(height: 5),
          Text(
            detail,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          if (status != null) ...[
            const SizedBox(height: 4),
            Text(
              status,
              style: theme.textTheme.labelMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
    final label = '$title · $detail';
    if (match != null) {
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: status == null ? label : '$label · $status',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(9),
          ),
          child: content,
        ),
      );
    }
    return OutlinedButton(
      onPressed: pick,
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        foregroundColor: colors.onSurface,
        backgroundColor: fill,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: Semantics(label: label, excludeSemantics: true, child: content),
    );
  }
}

class _ShapeBadge extends StatelessWidget {
  const _ShapeBadge(this.card);

  final FocusShiftCard card;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: outline),
    );
    final shapes = Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (var index = 0; index < card.quantity; index++)
          MemoryMatrixToken(shape: card.shape, texture: card.texture),
      ],
    );
    return DecoratedBox(
      decoration: decoration,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: card.frame == 1
            ? shapes
            : DecoratedBox(decoration: decoration, child: shapes),
      ),
    );
  }
}

String _rule(AppLocalizations copy, FocusShiftRule rule) => switch (rule) {
  FocusShiftRule.shape => copy.shapeDeductionShape,
  FocusShiftRule.texture => copy.shapeDeductionTexture,
  FocusShiftRule.quantity => copy.shapeDeductionQuantity,
  FocusShiftRule.frame => copy.ruleDiscoveryFrame,
};

String _value(AppLocalizations copy, FocusCriterion criterion) =>
    switch (criterion.rule) {
      FocusShiftRule.shape => matrixShapeName(
        copy,
        MatrixShape.values[criterion.value],
      ),
      FocusShiftRule.texture => matrixTextureName(
        copy,
        MatrixTexture.values[criterion.value],
      ),
      FocusShiftRule.quantity => '${criterion.value}',
      FocusShiftRule.frame => _frame(copy, criterion.value),
    };

String _frame(AppLocalizations copy, int layers) =>
    layers == 1 ? copy.ruleDiscoverySingle : copy.ruleDiscoveryDouble;
