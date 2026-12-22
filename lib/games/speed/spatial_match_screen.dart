import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/flash_then_hide.dart';
import '../framework/play/play.dart';
import '../math/quick_choice.dart';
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
      playRound: (context, run, act) {
        final d = run.puzzle.data;
        final question = run.puzzle;
        Widget card(int cell, int shape, String label) => Semantics(
          label: label,
          excludeSemantics: true,
          child: CuePiece(
            aspect: 1,
            most: 290,
            child: _Grid(side: d[0], cell: cell, shape: shape),
          ),
        );
        String label(int i) => i == SpatialMatchDeck.same
            ? copy.spatialMatchSame
            : copy.spatialMatchDifferent;
        return PlayRound(
          ask: PlayAsk(copy.spatialMatchPrompt),
          minBoard: 260,
          hold: 480,
          said: !run.reviewing
              ? null
              : run.correct
              ? copy.quickChoiceRight
              : copy.quickChoiceWrong,
          board: PlayStream(
            item: run.round,
            cue: FlashThenHide(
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
            count: 2,
            face: PlayTheme.of(context).face(run.round),
            option: (i) =>
                (look, ink) => PieceText(label(i), color: ink),
            optionLabel: label,
            look: (i) => gradedLook(
              i,
              answer: question.answerIndex,
              chosen: run.selected,
            ),
            settles: run.selected,
            busy: act == null,
            onAnswer: run.reviewing ? null : (i) => act?.call('$i'),
          ),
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

/// The shape in its cell; the others stay as pale places.
class _Grid extends StatelessWidget {
  const _Grid({required this.side, required this.cell, required this.shape});

  final int side;
  final int cell;
  final int shape;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < side; row++)
        Expanded(
          child: Row(
            textDirection: TextDirection.ltr,
            children: [
              for (var column = 0; column < side; column++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xffe9e0cc),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: row * side + column == cell
                        ? Padding(
                            padding: const EdgeInsets.all(4),
                            child: FittedBox(
                              child: Icon(
                                _shapes[shape],
                                color: PlayTone.onFace,
                                size: 48,
                              ),
                            ),
                          )
                        : const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
    ],
  );
}
