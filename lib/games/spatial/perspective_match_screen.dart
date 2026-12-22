import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import 'cube_pictures.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'perspective_match_rules.dart';
import 'perspective_match_session.dart';

class PerspectiveMatchScreen extends StatelessWidget {
  const PerspectiveMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PerspectiveMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PerspectiveMatchRun,
      PerspectiveMatchSession,
      PerspectiveMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.perspectiveMatchTitle,
      introduction: copy.perspectiveMatchIntro,
      resultTitle: copy.perspectiveMatchResult,
      resultSummary: (copy, run) =>
          copy.perspectiveMatchSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PerspectiveMatchTier.values[index];
        return copy.perspectiveMatchScope(
          tier.rounds,
          tier.views,
          tier.choices,
        );
      },
      practice: () => PerspectiveMatchRun(PerspectiveMatchDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePerspectiveMatch,
        latest: store.latestPerspectiveMatch,
        start: (seed, tier) => store.startPerspectiveMatch(
          seed: seed,
          tier: PerspectiveMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePerspectiveMatch(session, action, activeMs: elapsed),
        saveTime: store.savePerspectiveMatchTime,
        discard: store.discardPerspectiveMatch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  PerspectiveMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final object = puzzle.object;
  final view = switch (puzzle.view) {
    ProjectionView.front => copy.perspectiveMatchFront,
    ProjectionView.right => copy.perspectiveMatchRight,
    ProjectionView.top => copy.perspectiveMatchTop,
    ProjectionView.back => copy.perspectiveMatchBack,
    ProjectionView.left => copy.perspectiveMatchLeft,
  };
  final prompt = copy.perspectiveMatchPrompt(view);
  final model = PlayAsk(prompt, note: copy.perspectiveMatchOrientationLegend);
  final heights = PlayAsk(prompt, note: copy.perspectiveMatchOriginalHeights);
  final rule = puzzle.view == ProjectionView.top
      ? copy.perspectiveMatchTopRule
      : copy.perspectiveMatchSideRule;
  return pickRound(
    context,
    ask: run.heights ? heights : model,
    asks: [model, heights],
    right: PlayAsk(prompt, note: rule),
    wrong: PlayAsk(rule),
    said: '${copy.perspectiveMatchCorrect(puzzle.answerIndex + 1)}. $rule',
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.options.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) {
        final projection = puzzle.options[index];
        final tag = run.reviewing && index == puzzle.answerIndex
            ? copy.perspectiveMatchCorrect(index + 1)
            : index == run.selected
            ? copy.perspectiveMatchPicked(index + 1)
            : copy.perspectiveMatchChoice(index + 1);
        final squares = projection.visible
            .map(
              (cell) => copy.perspectiveMatchCell(
                cell ~/ projection.size + 1,
                cell % projection.size + 1,
              ),
            )
            .join(' · ');
        return '$tag · $squares';
      },
      pad: .08,
      content: (index, ink) {
        final projection = puzzle.options[index];
        return CellsPicture(
          rows: projection.size,
          columns: projection.size,
          ink: ink,
          shade: (r, c) =>
              projection.visible.contains(r * projection.size + c) ? 1 : 0,
        );
      },
      share: .42,
      stimulus: PlayStimulus(
        aspect: 1.4,
        least: 120,
        label: run.heights
            ? null
            : copy.perspectiveMatchModel(object.side, run.turn * 90),
        live: !run.heights,
        child: Builder(
          builder: (context) => run.heights
              ? CubeHeights(object)
              : CubePicture(
                  object,
                  turn: run.turn,
                  face: PlayTheme.of(context).face(run.round),
                  showOrientation: true,
                ),
        ),
      ),
      tools: (send) {
        VoidCallback? press(String action) =>
            send != null && run.canApply(action) ? () => send(action) : null;
        return PlayTools([
          PlayTool(
            icon: Icons.rotate_right_rounded,
            text: copy.perspectiveMatchRotate,
            label: copy.perspectiveMatchRotate,
            onTap: run.heights ? null : press(PerspectiveMatchRun.rotateAction),
          ),
          PlayTool(
            icon: run.heights
                ? Icons.view_in_ar_rounded
                : Icons.grid_on_rounded,
            text: run.heights
                ? copy.perspectiveMatchViewModel
                : copy.perspectiveMatchInspect,
            label: run.heights
                ? copy.perspectiveMatchViewModel
                : copy.perspectiveMatchInspect,
            onTap: press(PerspectiveMatchRun.inspectAction),
          ),
        ]);
      },
    ),
  );
}
