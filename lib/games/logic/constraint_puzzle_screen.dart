import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'constraint_puzzle_rules.dart';
import 'constraint_puzzle_session.dart';

class ConstraintPuzzleScreen extends StatelessWidget {
  const ConstraintPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ConstraintPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ConstraintPuzzleRun,
      ConstraintPuzzleSession,
      ConstraintPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.constraintPuzzleTitle,
      introduction: copy.constraintPuzzleIntro,
      resultTitle: copy.constraintPuzzleResult,
      resultSummary: (copy, run) =>
          copy.constraintPuzzleGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = ConstraintPuzzleTier.values[index];
        return copy.constraintPuzzleScope(tier.rounds, tier.items);
      },
      practice: () =>
          ConstraintPuzzleRun(const ConstraintPuzzleDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeConstraintPuzzle,
        latest: store.latestConstraintPuzzle,
        start: (seed, tier) => store.startConstraintPuzzle(
          seed: seed,
          tier: ConstraintPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveConstraintPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveConstraintPuzzleTime,
        discard: store.discardConstraintPuzzle,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ConstraintPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  if (!run.reviewing) {
    return [_Arrangement(key: ValueKey(run.round), run: run, act: act)];
  }
  final positions = List.generate(
    puzzle.positions.length,
    (item) => run.placed[item]!,
  );
  return [
    ChoiceHeading(
      copy.constraintPuzzleGrade(run.roundHits, puzzle.positions.length),
    ),
    const SizedBox(height: 10),
    Text(copy.constraintPuzzleSolution),
    const SizedBox(height: 8),
    _Slots(
      count: puzzle.positions.length,
      occupied: {
        for (final (item, slot) in puzzle.positions.indexed) slot: item,
      },
    ),
    const SizedBox(height: 14),
    for (final clue in puzzle.clues)
      Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(
          clue.matches(positions)
              ? copy.constraintPuzzleSatisfied(_description(copy, clue))
              : copy.constraintPuzzleViolated(_description(copy, clue)),
        ),
      ),
  ];
}

class _Arrangement extends StatefulWidget {
  const _Arrangement({super.key, required this.run, required this.act});

  final ConstraintPuzzleRun run;
  final ValueChanged<String>? act;

  @override
  State<_Arrangement> createState() => _ArrangementState();
}

class _ArrangementState extends State<_Arrangement> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final puzzle = run.puzzle;
    final placed = run.placed;
    final count = puzzle.positions.length;
    final act = widget.act;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(copy.constraintPuzzleArrange),
        const SizedBox(height: 8),
        Text(copy.constraintPuzzleHelp),
        const SizedBox(height: 12),
        for (final clue in puzzle.clues)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(_description(copy, clue)),
          ),
        const SizedBox(height: 10),
        Text(copy.constraintPuzzleProgress(placed.length, count)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (var item = 0; item < count; item++)
              ChoiceChip(
                selected: item == _selected,
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 10,
                ),
                label: Semantics(
                  label: copy.constraintPuzzleTile(_name(item)),
                  excludeSemantics: true,
                  child: Text(_name(item)),
                ),
                onSelected: act == null
                    ? null
                    : (_) => setState(() => _selected = item),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Text(copy.constraintPuzzleSelected(_name(_selected))),
        ),
        const SizedBox(height: 8),
        _Slots(
          count: count,
          selected: _selected,
          occupied: {
            for (final entry in placed.entries) entry.value: entry.key,
          },
          onPlace: act == null
              ? null
              : (slot) => act(ConstraintPuzzleRun.place(_selected, slot)),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed:
              act != null && run.canApply(ConstraintPuzzleRun.gradeAction)
              ? () => act(ConstraintPuzzleRun.gradeAction)
              : null,
          child: Text(copy.constraintPuzzleCheck),
        ),
      ],
    );
  }
}

class _Slots extends StatelessWidget {
  const _Slots({
    required this.count,
    required this.occupied,
    this.selected,
    this.onPlace,
  });

  final int count;
  final Map<int, int> occupied;
  final int? selected;
  final ValueChanged<int>? onPlace;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var slot = 0; slot < count; slot++)
          Builder(
            builder: (context) {
              final item = occupied[slot];
              final highlighted = item != null && item == selected;
              final onTap = onPlace != null && !highlighted
                  ? () => onPlace!(slot)
                  : null;
              return Semantics(
                container: true,
                excludeSemantics: true,
                label: item == null
                    ? copy.constraintPuzzleEmpty(slot + 1)
                    : copy.constraintPuzzleOccupied(slot + 1, _name(item)),
                button: onPlace == null ? null : true,
                enabled: onPlace == null ? null : onTap != null,
                onTap: onTap,
                child: Material(
                  color: item == null
                      ? colors.surfaceContainerLow
                      : colors.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: highlighted
                          ? colors.primary
                          : colors.outlineVariant,
                      width: highlighted ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 39,
                          minHeight: 50,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${slot + 1}',
                              style: theme.textTheme.labelSmall,
                            ),
                            if (item == null)
                              Icon(
                                Icons.horizontal_rule_rounded,
                                color: colors.onSurfaceVariant,
                              )
                            else
                              Text(
                                _name(item),
                                style: theme.textTheme.titleLarge,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

String _name(int item) => String.fromCharCode(65 + item);

String _description(AppLocalizations copy, PlacementClue clue) {
  final a = _name(clue.first);
  final b = clue.second == null ? '' : _name(clue.second!);
  final c = clue.third == null ? '' : _name(clue.third!);
  return switch (clue.kind) {
    PlacementClueKind.earlier => copy.constraintPuzzleEarlier(a, b),
    PlacementClueKind.justBefore => copy.constraintPuzzleJustBefore(a, b),
    PlacementClueKind.beside => copy.constraintPuzzleBeside(a, b),
    PlacementClueKind.apart => copy.constraintPuzzleApart(a, b),
    PlacementClueKind.between => copy.constraintPuzzleBetween(a, b, c),
    PlacementClueKind.edge => copy.constraintPuzzleEdge(a),
  };
}
