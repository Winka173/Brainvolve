import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'equation_builder_rules.dart';
import 'target_number_rules.dart';
import 'target_number_session.dart';

class TargetNumberScreen extends StatelessWidget {
  const TargetNumberScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TargetNumberStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TargetNumberRun,
      TargetNumberSession,
      TargetNumberConflict
    >(
      initialSeed: initialSeed,
      title: copy.targetNumberTitle,
      introduction: copy.targetNumberIntro,
      resultTitle: copy.targetNumberResult,
      resultSummary: (copy, run) =>
          copy.targetNumberSummary(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = TargetNumberTier.values[index];
        return copy.targetNumberScope(
          tier.rounds,
          tier.tiles,
          tier.operationCount,
        );
      },
      practice: () => TargetNumberRun(TargetNumberDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTargetNumber,
        latest: store.latestTargetNumber,
        start: (seed, tier) => store.startTargetNumber(
          seed: seed,
          tier: TargetNumberTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTargetNumber(session, action, activeMs: elapsed),
        saveTime: store.saveTargetNumberTime,
        discard: store.discardTargetNumber,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  TargetNumberRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final target = targetNumberLabel(run.puzzle.target);
  final review = run.reviewing;
  final brief = PlayAsk.tight(context);
  String sum(TargetExpression e) =>
      '${e.label} = ${targetNumberLabel(e.value)}'.replaceAll(' ', '\u00a0');
  if (review) {
    final answer = run.answer!;
    final verdict = run.correct
        ? copy.targetNumberHit(target)
        : copy.targetNumberMiss(target, targetNumberLabel(answer.value));
    return PlayRound(
      ask: PlayAsk(verdict, brief: brief),
      said: verdict,
      hold: 1800,
      minBoard: 200,
      board: Center(
        child: SingleChildScrollView(
          child: Column(
            spacing: 14,
            children: [
              for (final (title, e, right) in [
                (copy.targetNumberYourCalculation, answer, run.correct),
                if (!run.correct)
                  (copy.targetNumberExample, run.puzzle.witness, true),
              ]) ...[
                PlayTitle(title, size: 19),
                SizedBox(
                  height: 84,
                  child: PlayPiece(
                    quick: true,
                    look: right ? PieceLook.right : PieceLook.wrong,
                    label: sum(e).replaceAll('\u00a0', ' '),
                    content: (look, ink) => PieceText(
                      sum(e),
                      color: ink,
                      size: 30,
                      pad: const EdgeInsets.symmetric(horizontal: 26),
                      direction: TextDirection.ltr,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
  final lanes = run.lanes;
  final first = run.first, second = run.second;
  final step = switch ((first, second)) {
    (_, _) when run.answer != null => copy.targetNumberReady,
    (null, _) => copy.targetNumberChooseFirst,
    (_, null) => copy.targetNumberChooseSecond(
      targetNumberLabel(lanes[first!]!.value),
    ),
    (final a?, final b?) => copy.targetNumberChooseOperation(
      targetNumberLabel(lanes[a]!.value),
      targetNumberLabel(lanes[b]!.value),
    ),
  };
  final zero =
      run.puzzle.tier == TargetNumberTier.advanced &&
      second != null &&
      lanes[second]!.value.numerator == BigInt.zero;
  PlayAsk ask(String note) =>
      PlayAsk(copy.targetNumberGoal(target), note: note, brief: brief);
  return PlayRound(
    ask: ask(zero ? copy.targetNumberZeroDivisor : step),
    asks: [
      ask(copy.targetNumberChooseFirst),
      ask(copy.targetNumberChooseSecond('999')),
      ask(copy.targetNumberChooseOperation('999', '999')),
      ask(copy.targetNumberReady),
    ],
    minBoard: (lanes.length / 3).ceil() * 78 + 92,
    action: FilledButton(
      onPressed: act != null && run.canApply(TargetNumberRun.checkAction)
          ? () => act(TargetNumberRun.checkAction)
          : null,
      child: Text(copy.targetNumberCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act != null && run.canApply(TargetNumberRun.undoAction)
            ? () => act(TargetNumberRun.undoAction)
            : null,
        child: Text(copy.targetNumberUndo, textAlign: TextAlign.center),
      ),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => BoardAndPad(
        padHeight: 62,
        board: PlayGrid(
          count: lanes.length,
          columns: lanes.length == 4 ? 2 : 3,
          maxAspect: 1.5,
          builder: (context, i) => switch (lanes[i]) {
            null => const SizedBox(),
            final e => PlayPiece(
              // A new sum is a new piece.
              key: ValueKey((i, e.label)),
              order: i,
              look: first == i || second == i ? PieceLook.lit : PieceLook.idle,
              face: PlayTheme.of(context).face(run.round),
              selected: first == i || second == i,
              label: () {
                final name = copy.targetNumberOperand(
                  i + 1,
                  targetNumberLabel(e.value),
                );
                return first == i || second == i
                    ? copy.targetNumberSelected(name, first == i ? 1 : 2)
                    : name;
              }(),
              onTap: () => queue(TargetNumberRun.tileAction(i)),
              content: (look, ink) => Stack(
                fit: StackFit.expand,
                children: [
                  Column(
                    children: [
                      Expanded(
                        flex: 3,
                        child: PieceText(
                          targetNumberLabel(e.value),
                          color: ink,
                          size: 46,
                          direction: TextDirection.ltr,
                        ),
                      ),
                      if (!e.isLeaf)
                        Expanded(
                          child: PieceText(
                            e.label,
                            color: ink,
                            size: 16,
                            pad: const EdgeInsets.symmetric(horizontal: 6),
                            direction: TextDirection.ltr,
                          ),
                        ),
                    ],
                  ),
                  if (first == i || second == i)
                    PositionedDirectional(
                      top: 5,
                      start: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: ink,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: 24,
                          child: PieceText(
                            first == i ? '1' : '2',
                            color: PlayTone.lit,
                            size: 16,
                            pad: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          },
        ),
        pad: (beside) => Center(
          child: SizedBox(
            height: 62,
            child: PlayPad(
              most: 420,
              size: 36,
              face: PlayTone.plain,
              rows: [
                [
                  for (final operation in run.puzzle.tier.operators)
                    PadKey(
                      text: operation.symbol,
                      label: _operationName(copy, operation),
                      onTap:
                          run.canApply(
                            TargetNumberRun.operationAction(operation),
                          )
                          ? () => queue(
                              TargetNumberRun.operationAction(operation),
                            )
                          : null,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String _operationName(AppLocalizations copy, EquationOperator operation) =>
    switch (operation) {
      EquationOperator.add => copy.targetNumberAdd,
      EquationOperator.subtract => copy.targetNumberSubtract,
      EquationOperator.multiply => copy.targetNumberMultiply,
      EquationOperator.divide => copy.targetNumberDivide,
    };
