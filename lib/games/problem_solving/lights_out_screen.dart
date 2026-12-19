import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/puzzle_levels.dart';
import 'lights_out_rules.dart';
import 'lights_out_session.dart';

class LightsOutScreen extends StatelessWidget {
  const LightsOutScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final LightsOutStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LightsOutRun,
      LightsOutSession,
      LightsOutConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: LightsOutDeck.gameId,
      ruleLine: (copy) => copy.ruleLightsOut,
      title: copy.lightsOutTitle,
      introduction: copy.lightsOutIntro,
      resultTitle: copy.lightsOutResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = LightsOutTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => LightsOutRun(LightsOutDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeLightsOut,
        latest: store.latestLightsOut,
        start: (seed, tier) =>
            store.startLightsOut(seed: seed, tier: LightsOutTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveLightsOut(session, action, activeMs: elapsed),
        saveTime: store.saveLightsOutTime,
        discard: store.discardLightsOut,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  LightsOutRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final n = run.board.size;
  final input = run.reviewing ? null : act;
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct
                  ? copy.lightsOutSolved(run.used, run.board.fewest)
                  : copy.lightsOutOut)
            : copy.lightsOutLeft(
                run.lights.where((on) => on).length,
                run.pressesLeft,
              ),
      ),
    ),
    const SizedBox(height: 12),
    LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 360.0);
        return Center(
          child: Semantics(
            container: true,
            label: copy.gridBoard(n, n),
            child: SizedBox.square(
              dimension: size,
              child: GridView.count(
                crossAxisCount: n,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  for (var i = 0; i < n * n; i++)
                    Semantics(
                      button: true,
                      label: copy.gridCellLabel(
                        i ~/ n + 1,
                        i % n + 1,
                        run.lights[i] ? copy.lightsOutOn : copy.lightsOutOff,
                      ),
                      excludeSemantics: true,
                      onTap: input == null
                          ? null
                          : () => input(LightsOutRun.pressAction(i)),
                      child: GestureDetector(
                        onTap: input == null
                            ? null
                            : () => input(LightsOutRun.pressAction(i)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: run.lights[i]
                                ? const Color(0xfffde047)
                                : const Color(0xff334155),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: run.lights[i]
                                ? const [
                                    BoxShadow(
                                      color: Color(0x99facc15),
                                      blurRadius: 14,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: input != null && run.canApply(LightsOutRun.undoAction)
                ? () => input(LightsOutRun.undoAction)
                : null,
            icon: const Icon(Icons.undo_rounded),
            label: Text(copy.gridUndo),
          ),
          OutlinedButton.icon(
            onPressed: input != null && run.canApply(LightsOutRun.restartAction)
                ? () => input(LightsOutRun.restartAction)
                : null,
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(copy.gridRestart),
          ),
        ],
      ),
    ],
  ];
}
