import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../patterns/pattern_matrix_board.dart';
import 'focus_target_rules.dart';
import 'focus_target_session.dart';

class FocusTargetScreen extends StatelessWidget {
  const FocusTargetScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FocusTargetStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FocusTargetRun,
      FocusTargetSession,
      FocusTargetConflict
    >(
      initialSeed: initialSeed,
      title: copy.focusTargetTitle,
      introduction: copy.focusTargetIntro,
      resultTitle: copy.focusTargetResult,
      resultSummary: (copy, run) =>
          copy.focusTargetHits(run.hits, run.totalTargets),
      tierDescription: (index) {
        final tier = FocusTargetTier.values[index];
        return copy.focusTargetSize(tier.rounds, tier.rows * tier.columns);
      },
      practice: () => FocusTargetRun(const FocusTargetDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeFocusTarget,
        latest: store.latestFocusTarget,
        start: (seed, tier) => store.startFocusTarget(
          seed: seed,
          tier: FocusTargetTier.values[tier],
        ),
        save: (previous, action, elapsed) =>
            store.saveFocusTarget(previous, action, activeMs: elapsed),
        saveTime: store.saveFocusTargetTime,
        discard: store.discardFocusTarget,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  FocusTargetRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  final selected = run.selection;
  final targets = run.reviewing ? puzzle.targets : const <int>{};
  final example = describePatternTile(copy, puzzle.reference, true);
  return [
    ChoiceHeading(copy.focusTargetPrompt),
    const SizedBox(height: 8),
    Text(copy.focusTargetRule(puzzle.cue.name)),
    const SizedBox(height: 12),
    Semantics(
      label: copy.focusTargetReference(example),
      excludeSemantics: true,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Text(copy.focusTargetSample),
            Expanded(
              child: PatternGlyphs(
                tile: puzzle.reference,
                color: colors.onPrimaryContainer,
                usesMark: true,
              ),
            ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 10),
    Semantics(
      liveRegion: true,
      child: Text(
        run.reviewing
            ? copy.focusTargetHits(run.lastHits, puzzle.targetCount)
            : copy.focusTargetSelected(selected.length, puzzle.targetCount),
      ),
    ),
    const SizedBox(height: 10),
    LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final width =
            ((constraints.maxWidth - gap * (puzzle.columns - 1)) /
                    puzzle.columns)
                .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var index = 0; index < puzzle.tiles.length; index++)
              SizedBox(
                width: width,
                height: 58,
                child: _tile(
                  context,
                  copy,
                  run,
                  index,
                  selected.contains(index),
                  targets.contains(index),
                  act,
                ),
              ),
          ],
        );
      },
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 14),
      FilledButton(
        onPressed: act == null || !run.ready
            ? null
            : () => act(FocusTargetRun.submit),
        child: Text(copy.check),
      ),
    ],
  ];
}

Widget _tile(
  BuildContext context,
  AppLocalizations copy,
  FocusTargetRun run,
  int index,
  bool picked,
  bool target,
  ValueChanged<String>? act,
) {
  final colors = Theme.of(context).colorScheme;
  final visual = run.puzzle.tiles[index];
  final miss = run.reviewing && picked && !target;
  final hit = run.reviewing && target;
  final current = picked && !run.reviewing;
  final detail = describePatternTile(copy, visual, true);
  final state = hit
      ? copy.focusTargetMatch
      : miss
      ? copy.focusTargetMismatch
      : current
      ? copy.focusTargetPicked
      : '';
  final label = copy.focusTargetTile(index + 1, detail, state).trim();
  final enabled = act != null && run.canToggle(index);
  final background = hit
      ? colors.primaryContainer
      : miss
      ? colors.errorContainer
      : current
      ? colors.secondaryContainer
      : colors.surfaceContainerLow;
  final foreground = hit
      ? colors.onPrimaryContainer
      : miss
      ? colors.onErrorContainer
      : current
      ? colors.onSecondaryContainer
      : colors.onSurface;
  void select() => act!(index.toRadixString(20));
  return Semantics(
    button: true,
    selected: current,
    enabled: enabled,
    label: label,
    onTap: enabled ? select : null,
    excludeSemantics: true,
    child: OutlinedButton(
      onPressed: enabled ? select : null,
      style: OutlinedButton.styleFrom(
        backgroundColor: background,
        disabledBackgroundColor: background,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        padding: const EdgeInsets.all(4),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PatternGlyphs(tile: visual, color: foreground, usesMark: true),
          if (hit || miss || current)
            Positioned(
              right: 0,
              top: 0,
              child: Icon(
                miss ? CandyIcons.cross : CandyIcons.check,
                size: 12,
                color: foreground,
              ),
            ),
        ],
      ),
    ),
  );
}
