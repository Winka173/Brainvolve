import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'ratio_puzzle_rules.dart';
import 'ratio_puzzle_session.dart';

class RatioPuzzleScreen extends StatelessWidget {
  const RatioPuzzleScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RatioPuzzleStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RatioPuzzleRun,
      RatioPuzzleSession,
      RatioPuzzleConflict
    >(
      initialSeed: initialSeed,
      title: copy.ratioPuzzleTitle,
      introduction: copy.ratioPuzzleIntro,
      resultTitle: copy.ratioPuzzleResult,
      resultSummary: (copy, run) => copy.ratioPuzzleSummary(
        run.hits,
        run.roundCount,
        run.correctParts,
        run.gradedParts,
      ),
      tierDescription: (index) {
        final tier = RatioPuzzleTier.values[index];
        return copy.ratioPuzzleScope(tier.rounds, tier.forms);
      },
      practice: () => RatioPuzzleRun(const RatioPuzzleDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeRatioPuzzle,
        latest: store.latestRatioPuzzle,
        start: (seed, tier) => store.startRatioPuzzle(
          seed: seed,
          tier: RatioPuzzleTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRatioPuzzle(session, action, activeMs: elapsed),
        saveTime: store.saveRatioPuzzleTime,
        discard: store.discardRatioPuzzle,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  RatioPuzzleRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.board;
  final review = run.reviewing;
  final (first, second, given) = (puzzle.first, puzzle.second, puzzle.given);
  final ratio =
      puzzle.form == RatioPuzzleForm.equivalent ||
      puzzle.form == RatioPuzzleForm.split;
  final facts = switch (puzzle.form) {
    RatioPuzzleForm.equivalent => [
      copy.ratioPuzzleBaseRatio(first, second),
      copy.ratioPuzzleMissingRatio(given),
    ],
    RatioPuzzleForm.split => [
      copy.ratioPuzzleBaseRatio(first, second),
      copy.ratioPuzzleTotal(given),
    ],
    RatioPuzzleForm.mapDistance => [
      copy.ratioPuzzleMapScale(first, second),
      copy.ratioPuzzleGivenMap(given),
    ],
    RatioPuzzleForm.mapLength => [
      copy.ratioPuzzleMapScale(first, second),
      copy.ratioPuzzleGivenReal(given),
    ],
  };
  final step = switch (puzzle.form) {
    RatioPuzzleForm.equivalent => copy.ratioPuzzleMultiplier(
      puzzle.multiplier.toString(),
    ),
    RatioPuzzleForm.split => copy.ratioPuzzleShareUnit(
      puzzle.multiplier.toString(),
    ),
    RatioPuzzleForm.mapDistance => copy.ratioPuzzleToMeters(
      puzzle.multiplier.toString(),
    ),
    RatioPuzzleForm.mapLength => copy.ratioPuzzleToCentimeters(
      puzzle.multiplier.toString(),
    ),
  };
  String exact(int i) => copy.ratioPuzzleAnswer(
    _field(copy, puzzle.form, i),
    puzzle.answers[i].toString(),
    run.written(i),
  );
  final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
  return PlayRound(
    ask: PlayAsk(
      switch (puzzle.form) {
        RatioPuzzleForm.equivalent => copy.ratioPuzzleEquivalent,
        RatioPuzzleForm.split => copy.ratioPuzzleSplit,
        RatioPuzzleForm.mapDistance => copy.ratioPuzzleMapDistance,
        RatioPuzzleForm.mapLength => copy.ratioPuzzleMapLength,
      },
      note: copy.ratioPuzzleInputHint,
      brief: large,
    ),
    said: review
        ? saidVerdict(
            context,
            run.correct,
            [for (var i = 0; i < run.responseCount; i++) exact(i)].join('. '),
          )
        : null,
    minBoard: NumberStage.least(names: true) + 10,
    action: FilledButton(
      onPressed: act != null && run.canApply(RatioPuzzleRun.checkAction)
          ? () => act(RatioPuzzleRun.checkAction)
          : null,
      child: Text(copy.ratioPuzzleCheck, textAlign: TextAlign.center),
    ),
    board: NumberStage(
      run: run,
      send: act,
      can: run.canApply,
      face: PlayTheme.of(context).face(run.round),
      aspect: 2.6,
      cue: Column(
        children: [
          Expanded(child: CueLines(facts)),
          if (ratio)
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _RatioBar(first, second),
              ),
            ),
        ],
      ),
      slots: [
        for (var i = 0; i < run.responseCount; i++)
          TypeSlot(
            name: _field(copy, puzzle.form, i),
            text: run.written(i),
            label: copy.ratioPuzzleDraft(
              _field(copy, puzzle.form, i),
              run.written(i).isEmpty ? copy.ratioPuzzleBlank : run.written(i),
            ),
            active: i == run.active && !review,
            right: review
                ? parseRatioPuzzleAnswer(run.written(i)) == puzzle.answers[i]
                : null,
            answer: puzzle.answers[i].toString(),
            onTap: act == null || review || run.responseCount == 1
                ? null
                : () {
                    if (i != run.active) act(RatioPuzzleRun.selectAction(i));
                  },
          ),
      ],
      erase: RatioPuzzleRun.eraseAction,
      eraseLabel: copy.missingNumberDelete,
      check: RatioPuzzleRun.checkAction,
      keys: {LogicalKeyboardKey.delete: RatioPuzzleRun.clearAction},
      extra: (
        action: RatioPuzzleRun.slashAction,
        text: '/',
        label: copy.ratioPuzzleSlash,
        keys: {LogicalKeyboardKey.slash, LogicalKeyboardKey.numpadDivide},
      ),
      review: review && !run.correct
          ? SingleChildScrollView(
              child: PlayLines([
                step,
                for (var i = 0; i < run.responseCount; i++) exact(i),
              ]),
            )
          : null,
    ),
  );
}

/// The two parts against each other.
class _RatioBar extends StatelessWidget {
  const _RatioBar(this.first, this.second);

  final int first, second;

  @override
  Widget build(BuildContext context) {
    Widget part(int flex, Color color) => Expanded(
      flex: flex,
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
    return Row(
      spacing: 3,
      children: [
        part(first, PlayTone.mixed[0]),
        part(second, PlayTone.mixed[1]),
      ],
    );
  }
}

String _field(AppLocalizations copy, RatioPuzzleForm form, int index) =>
    switch (form) {
      RatioPuzzleForm.equivalent => copy.ratioPuzzleMissing,
      RatioPuzzleForm.split =>
        index == 0 ? copy.ratioPuzzleFirstShare : copy.ratioPuzzleSecondShare,
      RatioPuzzleForm.mapDistance => copy.ratioPuzzleMeters,
      RatioPuzzleForm.mapLength => copy.ratioPuzzleCentimeters,
    };
