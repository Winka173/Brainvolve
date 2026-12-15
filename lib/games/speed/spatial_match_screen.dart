import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/flash_then_hide.dart';
import '../math/quick_choice.dart';
import '../math/quick_choice_board.dart';
import 'spatial_match_rules.dart';
import 'spatial_match_session.dart';

const _shapes = [
  Icons.circle,
  Icons.square_rounded,
  Icons.change_history_rounded,
  Icons.star_rounded,
];

class SpatialMatchScreen extends StatelessWidget {
  const SpatialMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SpatialMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SpatialMatchRun,
      SpatialMatchSession,
      SpatialMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.spatialMatchTitle,
      introduction: copy.spatialMatchIntro,
      resultTitle: copy.spatialMatchResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SpatialMatchTier.values[index];
        return copy.spatialMatchScope(tier.rounds, tier.side, tier.side);
      },
      practice: () => QuickChoiceRun(SpatialMatchDeck.practice().questions),
      buildBoard: (context, run, act) {
        final d = run.puzzle.data;
        Widget card(int cell, int shape, String label) => Semantics(
          label: label,
          excludeSemantics: true,
          child: _Grid(side: d[0], cell: cell, shape: shape),
        );
        return quickChoiceBoard(
          context,
          run,
          act,
          heading: copy.spatialMatchPrompt,
          prompt: FlashThenHide(
            key: ValueKey('spatial-${run.round}'),
            showMs: d[1],
            shown: card(
              d[2],
              d[3],
              copy.spatialMatchFirst(d[2] ~/ d[0] + 1, d[2] % d[0] + 1),
            ),
            hidden: card(
              d[4],
              d[5],
              copy.spatialMatchSecond(d[4] ~/ d[0] + 1, d[4] % d[0] + 1),
            ),
          ),
          optionLabel: (i, option) => i == SpatialMatchDeck.same
              ? copy.spatialMatchSame
              : copy.spatialMatchDifferent,
        );
      },
      actions: (
        active: store.activeSpatialMatch,
        latest: store.latestSpatialMatch,
        start: (seed, tier) => store.startSpatialMatch(
          seed: seed,
          tier: SpatialMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSpatialMatch(session, action, activeMs: elapsed),
        saveTime: store.saveSpatialMatchTime,
        discard: store.discardSpatialMatch,
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.side, required this.cell, required this.shape});

  final int side;
  final int cell;
  final int shape;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 240.0);
        return Center(
          child: SizedBox.square(
            dimension: size,
            child: GridView.count(
              crossAxisCount: side,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                for (var i = 0; i < side * side; i++)
                  Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: i == cell
                        ? Icon(
                            _shapes[shape],
                            color: scheme.primary,
                            size: size / side * .6,
                          )
                        : null,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
