import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  FocusTargetRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final picked = run.selection;
  final review = run.reviewing;
  final targets = review ? puzzle.targets : const <int>{};
  final count = copy.focusTargetSelected(picked.length, puzzle.targetCount);
  final rule = copy.focusTargetRule(puzzle.cue.name);
  final found = copy.focusTargetHits(run.lastHits, puzzle.targetCount);
  final brief = PlayAsk.tight(context);
  final ask = PlayAsk(
    copy.focusTargetPrompt,
    note: rule,
    line: count,
    brief: brief,
  );
  final sample = copy.focusTargetReference(
    describePatternTile(copy, puzzle.reference, true),
  );
  return PlayRound(
    ask: review && !run.correct
        ? PlayAsk(found, note: rule, brief: brief)
        : ask,
    asks: [
      ask,
      PlayAsk(found, note: rule, brief: brief),
    ],
    minBoard: SampleBoard.least(
      puzzle.tiles.length ~/ puzzle.columns * 57.0 + 24,
    ),
    said: review ? found : null,
    action: FilledButton(
      onPressed: act == null || !run.ready
          ? null
          : () => act(FocusTargetRun.submit),
      child: Text(copy.check),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => SampleBoard(
        label: sample,
        sample: PatternGlyphs(
          tile: puzzle.reference,
          color: PlayTone.onFace,
          usesMark: true,
          fill: true,
        ),
        board: PlayGrid(
          count: puzzle.tiles.length,
          columns: puzzle.columns,
          maxAspect: 1.25,
          builder: (context, i) {
            final mine = picked.contains(i), target = targets.contains(i);
            return PlayPiece(
              order: i,
              look: markLook(marked: mine, target: target, graded: review),
              face: PlayTheme.of(context).face(run.round),
              selected: review ? null : mine,
              label: copy
                  .focusTargetTile(
                    i + 1,
                    describePatternTile(copy, puzzle.tiles[i], true),
                    target
                        ? copy.focusTargetMatch
                        : !mine
                        ? ''
                        : review
                        ? copy.focusTargetMismatch
                        : copy.focusTargetPicked,
                  )
                  .trim(),
              onTap: run.canToggle(i) ? () => queue(i.toRadixString(20)) : null,
              content: (look, ink) => MarkFace(
                look,
                ink,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: PatternGlyphs(
                    tile: puzzle.tiles[i],
                    color: ink,
                    usesMark: true,
                    fill: true,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
