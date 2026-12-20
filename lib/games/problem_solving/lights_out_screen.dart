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
      progress: (run) {
        final start = run.board.lights.where((on) => on).length;
        if (start == 0) return null;
        return 1 - run.lights.where((on) => on).length / start;
      },
      par: (run) => run.board.fewest,
      levelDifficulty: (seed, tier) => LightsOutDeck(
        seed: seed,
        tier: LightsOutTier.values[tier],
      ).boards.fold<int>(0, (sum, b) => sum + b.fewest).toDouble(),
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
                        // Each flip pops the cell once; lit cells are
                        // bulbs with a hot centre and a halo.
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey((i, run.lights[i])),
                          tween: Tween(
                            begin: MediaQuery.disableAnimationsOf(context)
                                ? 1
                                : .82,
                            end: 1,
                          ),
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, child) =>
                              Transform.scale(scale: scale, child: child),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              gradient: run.lights[i]
                                  ? const RadialGradient(
                                      colors: [
                                        Color(0xfffffbe0),
                                        Color(0xfffde047),
                                        Color(0xfff59e0b),
                                      ],
                                      stops: [0, .55, 1],
                                    )
                                  : const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xff3b4a60),
                                        Color(0xff253043),
                                      ],
                                    ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: run.lights[i]
                                    ? const Color(0xfffff3b0)
                                    : const Color(0xff4b5b73),
                                width: 1.5,
                              ),
                              boxShadow: run.lights[i]
                                  ? const [
                                      BoxShadow(
                                        color: Color(0xaafacc15),
                                        blurRadius: 18,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : null,
                            ),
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
