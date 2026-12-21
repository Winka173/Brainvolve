import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'difference_hunt_art.dart';
import 'difference_hunt_rules.dart';
import 'difference_hunt_session.dart';

class DifferenceHuntScreen extends StatelessWidget {
  const DifferenceHuntScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DifferenceHuntStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DifferenceHuntRun,
      DifferenceHuntSession,
      DifferenceHuntConflict
    >(
      initialSeed: initialSeed,
      title: copy.differenceHuntTitle,
      introduction: copy.differenceHuntIntro,
      resultTitle: copy.differenceHuntResult,
      resultSummary: (copy, run) => copy.differenceHuntGrade(
        run.hits,
        run.roundCount * run.puzzle.changes.length,
      ),
      tierDescription: (index) {
        final tier = DifferenceHuntTier.values[index];
        return copy.differenceHuntScope(
          tier.rounds,
          tier.count,
          tier.rows * tier.columns,
        );
      },
      practice: () => DifferenceHuntRun(DifferenceHuntDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeDifferenceHunt,
        latest: store.latestDifferenceHunt,
        start: (seed, tier) => store.startDifferenceHunt(
          seed: seed,
          tier: DifferenceHuntTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDifferenceHunt(session, action, activeMs: elapsed),
        saveTime: store.saveDifferenceHuntTime,
        discard: store.discardDifferenceHunt,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  DifferenceHuntRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final count = puzzle.changes.length;
  return [
    ChoiceHeading(
      run.reviewing
          ? copy.differenceHuntGrade(run.matches, count)
          : copy.differenceHuntCompare,
    ),
    const SizedBox(height: 6),
    if (!run.reviewing)
      Text(copy.differenceHuntSelected(run.picked.length, count)),
    const SizedBox(height: 8),
    _Comparison(key: const ValueKey('scene-comparison'), run: run, act: act),
    const SizedBox(height: 10),
    if (run.reviewing)
      for (final cell in puzzle.changes.keys.toList()..sort())
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            copy.differenceHuntChanged(
              _coordinate(puzzle, cell),
              _sceneText(copy, puzzle.before[cell]),
              _sceneText(copy, puzzle.after[cell]),
            ),
          ),
        )
    else
      FilledButton(
        onPressed: act != null && run.canApply(DifferenceHuntRun.gradeAction)
            ? () => act(DifferenceHuntRun.gradeAction)
            : null,
        child: Text(copy.differenceHuntCheck),
      ),
  ];
}

class _Comparison extends StatefulWidget {
  const _Comparison({super.key, required this.run, required this.act});

  final DifferenceHuntRun run;
  final ValueChanged<String>? act;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
  var _second = false;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final before = _Scene(
          title: copy.differenceHuntFirst,
          second: false,
          run: widget.run,
          act: widget.act,
        );
        final after = _Scene(
          title: copy.differenceHuntSecond,
          second: true,
          run: widget.run,
          act: widget.act,
        );
        if (constraints.maxWidth >= 520) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: before),
              const SizedBox(width: 10),
              Expanded(child: after),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final second in [false, true])
                  ChoiceChip(
                    label: Text(
                      second
                          ? copy.differenceHuntSecond
                          : copy.differenceHuntFirst,
                    ),
                    selected: _second == second,
                    onSelected: (_) => setState(() => _second = second),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            _second ? after : before,
          ],
        );
      },
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({
    required this.title,
    required this.second,
    required this.run,
    required this.act,
  });

  final String title;
  final bool second;
  final DifferenceHuntRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tier = run.puzzle.tier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: 5),
        AspectRatio(
          aspectRatio: tier.columns / tier.rows,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                for (var row = 0; row < tier.rows; row++)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var column = 0; column < tier.columns; column++)
                          Expanded(
                            child: _cell(context, row * tier.columns + column),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, int cell) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final tile = (second ? puzzle.after : puzzle.before)[cell];
    final picked = run.picked.contains(cell);
    final changed = puzzle.changes.containsKey(cell);
    final label = copy.differenceHuntCell(
      title,
      _coordinate(puzzle, cell),
      _sceneText(copy, tile),
    );
    final error = run.reviewing && picked != changed;
    final fill = error
        ? colors.errorContainer
        : picked
        ? colors.primaryContainer
        : cell.isEven
        ? colors.surfaceContainer
        : colors.surfaceContainerLow;
    final icon = run.reviewing && picked != changed
        ? changed
              ? Icons.add_circle_outline
              : CandyIcons.cross
        : picked
        ? CandyIcons.check
        : null;
    final content = Stack(
      fit: StackFit.expand,
      children: [
        Center(child: GardenSceneIcon(tile)),
        if (icon != null)
          PositionedDirectional(
            top: 3,
            end: 3,
            child: Icon(
              icon,
              size: 16,
              color: error
                  ? colors.onErrorContainer
                  : colors.onPrimaryContainer,
            ),
          ),
      ],
    );
    final action = DifferenceHuntRun.pick(cell);
    return Padding(
      padding: const EdgeInsets.all(1.4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: picked || error
                ? error
                      ? colors.error
                      : colors.primary
                : colors.outlineVariant,
          ),
        ),
        child: run.reviewing
            ? Semantics(
                container: true,
                excludeSemantics: true,
                label: copy.differenceHuntReviewCell(
                  label,
                  changed
                      ? picked
                            ? copy.differenceHuntFound
                            : copy.differenceHuntMissed
                      : picked
                      ? copy.differenceHuntExtra
                      : copy.differenceHuntUnchanged,
                ),
                child: content,
              )
            : MergeSemantics(
                child: Semantics(
                  checked: picked,
                  child: TextButton(
                    onPressed: act != null && run.canApply(action)
                        ? () => act!(action)
                        : null,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                    ),
                    child: Semantics(
                      label: label,
                      excludeSemantics: true,
                      child: content,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

String _coordinate(DifferenceHuntPuzzle puzzle, int cell) {
  final columns = puzzle.tier.columns;
  return '${String.fromCharCode(65 + cell % columns)}${cell ~/ columns + 1}';
}

String _sceneText(AppLocalizations copy, SceneTile tile) => switch (tile.item) {
  GardenDetail.empty => copy.differenceHuntEmpty,
  GardenDetail.flowers => copy.differenceHuntFlowers(tile.detail),
  GardenDetail.stones => copy.differenceHuntStones(tile.detail),
  GardenDetail.mushrooms => copy.differenceHuntMushrooms(tile.detail),
  GardenDetail.lantern => copy.differenceHuntLantern(tile.detail),
  GardenDetail.reeds => copy.differenceHuntReeds(tile.detail),
  GardenDetail.pond => copy.differenceHuntPond(tile.detail),
};
