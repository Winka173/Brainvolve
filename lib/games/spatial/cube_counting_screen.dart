import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'cube_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'cube_counting_rules.dart';
import 'cube_counting_session.dart';

class CubeCountingScreen extends StatelessWidget {
  const CubeCountingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CubeCountingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      CubeCountingRun,
      CubeCountingSession,
      CubeCountingConflict
    >(
      initialSeed: initialSeed,
      title: copy.cubeTitle,
      introduction: copy.cubeIntro,
      resultTitle: copy.cubeResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = CubeCountingTier.values[index];
        return copy.cubeScope(tier.rounds, tier.side, tier.maxHeight);
      },
      practice: () => CubeCountingRun(const CubeCountingDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeCubeCounting,
        latest: store.latestCubeCounting,
        start: (seed, tier) => store.startCubeCounting(
          seed: seed,
          tier: CubeCountingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveCubeCounting(session, action, activeMs: elapsed),
        saveTime: store.saveCubeCountingTime,
        discard: store.discardCubeCounting,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  CubeCountingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final counts = copy.cubeExplanation(
    [
      for (var layer = 1; layer <= puzzle.height; layer++)
        puzzle.layer(layer).length,
    ].join(' + '),
    puzzle.answer,
  );
  final review = copy.cubeReview(
    puzzle.choices[run.selected ?? 0],
    puzzle.answer,
  );
  return pickRound(
    context,
    ask: PlayAsk(copy.cubePrompt, note: copy.cubeLayersHelp),
    right: PlayAsk(copy.cubeRight(puzzle.answer), note: counts),
    wrong: PlayAsk(review, note: counts),
    said: run.correct
        ? '${copy.cubeRight(puzzle.answer)} $counts'
        : '$review $counts',
    board: _pick(context, run, act),
    view: _CubeBoard(key: ValueKey(run.round), run: run, act: act),
  );
}

PlayPick _pick(
  BuildContext context,
  CubeCountingRun run,
  ValueChanged<String>? act, {
  int turn = 0,
  int layer = 0,
  ValueChanged<int>? onLayer,
  VoidCallback? onTurn,
}) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final cubes = puzzle.layer(layer);
  bool filled(int row, int column) =>
      cubes.contains(puzzle.rotatedIndex(row, column, turn));
  return PlayPick(
    run: run,
    buffered: false,
    send: act,
    count: puzzle.choices.length,
    answer: puzzle.answerIndex,
    selected: run.selected,
    label: (index) => '${puzzle.choices[index]}',
    content: (index, ink) => FigureText('${puzzle.choices[index]}', ink),
    maxAspect: 1.1,
    share: .46,
    stimulus: PlayStimulus(
      aspect: 1.25,
      least: 130,
      live: true,
      corner: PlayTool(
        icon: Icons.rotate_right_rounded,
        label: copy.cubeRotate,
        raised: true,
        onTap: onTurn ?? () {},
      ),
      label: layer == 0
          ? copy.cubeWholeDescription(puzzle.side, puzzle.height)
          : copy.cubeLayerDescription(
              layer,
              [
                for (var row = 0; row < puzzle.side; row++)
                  for (var col = 0; col < puzzle.side; col++)
                    if (filled(row, col)) copy.cubeCell(row + 1, col + 1),
              ].join('; '),
            ),
      child: Builder(
        builder: (context) {
          final tone = PlayTheme.of(context);
          return layer == 0
              ? CubePicture(puzzle, turn: turn, face: tone.face(run.round))
              : CellsPicture(
                  rows: puzzle.side,
                  columns: puzzle.side,
                  ink: tone.ink,
                  shade: (row, col) => filled(row, col) ? 1 : 0,
                );
        },
      ),
    ),
    tools: (_) => PlayTools([
      for (var i = 0; i <= puzzle.height; i++)
        PlayTool(
          icon: i == 0 ? Icons.view_in_ar_rounded : null,
          figure: i == 0 ? null : '$i',
          label: i == 0 ? copy.cubeWhole : copy.cubeLayer(i),
          selected: layer == i,
          onTap: () => onLayer?.call(i),
        ),
    ]),
  );
}

/// Remembers how the player looks at the cubes.
class _CubeBoard extends StatefulWidget {
  const _CubeBoard({super.key, required this.run, required this.act});

  final CubeCountingRun run;
  final ValueChanged<String>? act;

  @override
  State<_CubeBoard> createState() => _CubeBoardState();
}

class _CubeBoardState extends State<_CubeBoard> {
  int _turn = 0;
  int _layer = 0;

  @override
  Widget build(BuildContext context) => _pick(
    context,
    widget.run,
    widget.act,
    turn: _turn,
    layer: _layer,
    onLayer: (layer) => setState(() => _layer = layer),
    onTurn: () => setState(() => _turn = (_turn + 1) % 4),
  );
}
