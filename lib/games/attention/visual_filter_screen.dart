import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'visual_filter_rules.dart';
import 'visual_filter_session.dart';

class VisualFilterScreen extends StatelessWidget {
  const VisualFilterScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VisualFilterStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VisualFilterRun,
      VisualFilterSession,
      VisualFilterConflict
    >(
      initialSeed: initialSeed,
      title: copy.visualFilterTitle,
      introduction: copy.visualFilterIntro,
      resultTitle: copy.visualFilterResult,
      resultSummary: (copy, run) =>
          copy.visualFilterSummary(run.hits, run.misses, run.falseMarks),
      tierDescription: (index) {
        final tier = VisualFilterTier.values[index];
        return copy.visualFilterScope(tier.rounds, tier.tiles);
      },
      practice: () => VisualFilterRun(VisualFilterDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeVisualFilter,
        latest: store.latestVisualFilter,
        start: (seed, tier) => store.startVisualFilter(
          seed: seed,
          tier: VisualFilterTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveVisualFilter(session, action, activeMs: elapsed),
        saveTime: store.saveVisualFilterTime,
        discard: store.discardVisualFilter,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  VisualFilterRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final rule = run.panel.rule;
  final picked = run.picked;
  final answers = run.reviewing ? run.panel.matches : const <int>{};
  return [
    ChoiceHeading(switch (rule.join) {
      FilterJoin.both => copy.visualFilterBoth,
      FilterJoin.either => copy.visualFilterEither,
      FilterJoin.exactlyOne => copy.visualFilterExclusive,
    }),
    const SizedBox(height: 8),
    _RuleCard(rule: rule),
    const SizedBox(height: 12),
    if (run.reviewing)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          copy.visualFilterSummary(
            picked.intersection(answers).length,
            answers.difference(picked).length,
            picked.difference(answers).length,
          ),
        ),
      ),
    _Cards(run: run, act: act, picked: picked, answers: answers),
    if (!run.reviewing) ...[
      const SizedBox(height: 8),
      Text(copy.visualFilterSelected(picked.length)),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: act == null ? null : () => act(VisualFilterRun.checkAction),
        child: Text(copy.visualFilterCheck),
      ),
    ],
  ];
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule});

  final VisualFilterRule rule;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.primary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TraitLine(
              shape: rule.shape,
              texture: MatrixTexture.outline,
              label: copy.visualFilterShape(matrixShapeName(copy, rule.shape)),
            ),
            _TraitLine(
              shape: MatrixShape.square,
              texture: rule.texture,
              label: copy.visualFilterTexture(
                matrixTextureName(copy, rule.texture),
              ),
            ),
            if (rule.excluded case final count?)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 7,
                  top: 4,
                  bottom: 3,
                ),
                child: Text(
                  copy.visualFilterExclude(count),
                  style: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TraitLine extends StatelessWidget {
  const _TraitLine({
    required this.shape,
    required this.texture,
    required this.label,
  });

  final MatrixShape shape;
  final MatrixTexture texture;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Padding(
        padding: const EdgeInsets.all(4),
        child: MemoryMatrixToken(shape: shape, texture: texture),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    ],
  );
}

class _Cards extends StatelessWidget {
  const _Cards({
    required this.run,
    required this.act,
    required this.picked,
    required this.answers,
  });

  final VisualFilterRun run;
  final ValueChanged<String>? act;
  final Set<int> picked;
  final Set<int> answers;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 510
          ? 4
          : constraints.maxWidth >= 350
          ? 3
          : 2;
      final width = (constraints.maxWidth - 6 * (columns - 1)) / columns;
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (index, tile) in run.panel.tiles.indexed)
            SizedBox(
              width: width,
              height: 64,
              child: _FilterCard(
                index: index,
                tile: tile,
                status: _status(
                  run.reviewing,
                  picked.contains(index),
                  answers.contains(index),
                ),
                onPressed: act == null || run.reviewing
                    ? null
                    : () => act!(VisualFilterRun.mark(index)),
              ),
            ),
        ],
      );
    },
  );
}

enum _FilterStatus { eligible, marked, correct, missed, falseMark, different }

_FilterStatus _status(bool review, bool picked, bool matches) =>
    switch ((review, picked, matches)) {
      (false, true, _) => _FilterStatus.marked,
      (false, false, _) => _FilterStatus.eligible,
      (true, true, true) => _FilterStatus.correct,
      (true, false, true) => _FilterStatus.missed,
      (true, true, false) => _FilterStatus.falseMark,
      (true, false, false) => _FilterStatus.different,
    };

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.index,
    required this.tile,
    required this.status,
    required this.onPressed,
  });

  final int index;
  final FilterTile tile;
  final _FilterStatus status;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final identity = copy.visualFilterCard(
      index + 1,
      matrixShapeName(copy, tile.shape),
      matrixTextureName(copy, tile.texture),
      tile.quantity,
    );
    final (label, color, outline, icon) = switch (status) {
      _FilterStatus.eligible => (
        identity,
        colors.surfaceContainerLowest,
        colors.outlineVariant,
        null,
      ),
      _FilterStatus.marked => (
        copy.visualFilterCardSelected(identity),
        colors.primaryContainer,
        colors.primary,
        CandyIcons.check,
      ),
      _FilterStatus.correct => (
        copy.visualFilterCardCorrect(identity),
        colors.tertiaryContainer,
        colors.tertiary,
        CandyIcons.check,
      ),
      _FilterStatus.missed => (
        copy.visualFilterCardMissed(identity),
        colors.errorContainer,
        colors.error,
        Icons.remove_rounded,
      ),
      _FilterStatus.falseMark => (
        copy.visualFilterCardExtra(identity),
        colors.errorContainer,
        colors.error,
        CandyIcons.cross,
      ),
      _FilterStatus.different => (
        copy.visualFilterCardDifferent(identity),
        colors.surfaceContainerLowest,
        colors.outlineVariant,
        null,
      ),
    };
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          padding: const EdgeInsets.all(4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: color,
          disabledBackgroundColor: color,
          side: BorderSide(color: outline, width: icon == null ? 1 : 2),
        ),
        child: Semantics(
          label: label,
          excludeSemantics: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var item = 0; item < tile.quantity; item++)
                        MemoryMatrixToken(
                          shape: tile.shape,
                          texture: tile.texture,
                        ),
                    ],
                  ),
                ),
              ),
              if (icon != null)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Icon(icon, size: 14, color: outline),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
