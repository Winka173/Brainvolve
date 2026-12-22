import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'equation_builder_rules.dart';
import 'equation_builder_session.dart';

class EquationBuilderScreen extends StatelessWidget {
  const EquationBuilderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final EquationBuilderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      EquationBuilderRun,
      EquationBuilderSession,
      EquationBuilderConflict
    >(
      initialSeed: initialSeed,
      title: copy.equationBuilderTitle,
      introduction: copy.equationBuilderIntro,
      resultTitle: copy.equationBuilderResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = EquationBuilderTier.values[index];
        return copy.equationBuilderScope(
          tier.rounds,
          tier.leftTerms + tier.rightTerms,
        );
      },
      practice: () => EquationBuilderRun(EquationBuilderDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeEquationBuilder,
        latest: store.latestEquationBuilder,
        start: (seed, tier) => store.startEquationBuilder(
          seed: seed,
          tier: EquationBuilderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveEquationBuilder(session, action, activeMs: elapsed),
        saveTime: store.saveEquationBuilderTime,
        discard: store.discardEquationBuilder,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  EquationBuilderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final layout = run.slots;
  final review = run.reviewing;
  final left = run.leftValue, right = run.rightValue;
  final example = [
    for (final index in puzzle.example) _symbol(puzzle.tiles[index]),
  ];
  final verdict = left == null || right == null
      ? copy.equationBuilderInvalid
      : copy.equationBuilderValues('$left', '$right');
  final ask = PlayAsk(
    copy.equationBuilderPrompt,
    note: puzzle.needsNumber(run.active)
        ? copy.equationBuilderChooseNumber
        : copy.equationBuilderChooseOperator,
  );
  final wrong = PlayAsk(
    copy.equationBuilderPrompt,
    note: verdict,
    line: copy.equationBuilderExample(
      example.take(puzzle.leftLength).join(' '),
      example.skip(puzzle.leftLength).join(' '),
    ),
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [
      for (final note in [
        copy.equationBuilderChooseNumber,
        copy.equationBuilderChooseOperator,
      ])
        PlayAsk(copy.equationBuilderPrompt, note: note),
      wrong,
    ],
    said: review ? saidVerdict(context, run.correct, verdict) : null,
    minBoard: 330,
    action: FilledButton(
      onPressed: act != null && run.canApply(EquationBuilderRun.checkAction)
          ? () => act(EquationBuilderRun.checkAction)
          : null,
      child: Text(copy.equationBuilderCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act != null && run.canApply(EquationBuilderRun.clearAction)
            ? () => act(EquationBuilderRun.clearAction)
            : null,
        child: Text(copy.equationBuilderClear, textAlign: TextAlign.center),
      ),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) {
        void put(int piece) => queue(EquationBuilderRun.tileAction(piece));
        return PlaySlots(
          rows: [puzzle.leftLength, layout.length - puzzle.leftLength],
          joins: const {0: '='},
          at: layout,
          active: review ? null : run.active,
          share: .46,
          slotSize: const Size(70, 74),
          size: 38,
          columns: puzzle.tiles.length > 8 ? 5 : 4,
          face: PlayTheme.of(context).face(run.round),
          look: review
              ? (_) => run.correct ? PieceLook.right : PieceLook.wrong
              : null,
          slotHint: (place) => puzzle.needsNumber(place) ? '?' : '±',
          slotLabel: (place) => copy.equationBuilderSlot(
            place + 1,
            puzzle.needsNumber(place)
                ? copy.equationBuilderNumber
                : copy.equationBuilderOperator,
            copy.equationBuilderEmpty,
          ),
          onSlot: review
              ? null
              : (place) => queue(EquationBuilderRun.slotAction(place)),
          onPiece: review ? null : put,
          onDrop: (piece, place) {
            if (place == null) return;
            if (place != run.active) {
              queue(EquationBuilderRun.slotAction(place));
            }
            put(piece);
          },
          pieces: [
            for (final (i, token) in puzzle.tiles.indexed)
              SlotPiece(
                text: _symbol(token),
                label: copy.equationBuilderTile(i + 1, _value(copy, token)),
                placedLabel: copy.equationBuilderSlot(
                  layout.indexOf(i) + 1,
                  token.isNumber
                      ? copy.equationBuilderNumber
                      : copy.equationBuilderOperator,
                  _value(copy, token),
                ),
                // Signs stand apart from numbers.
                face: token.isNumber ? null : PlayTone.plain,
                direction: TextDirection.ltr,
              ),
          ],
        );
      },
    ),
  );
}

String _symbol(EquationToken token) =>
    token.number?.toString() ?? token.operator!.symbol;

String _value(AppLocalizations copy, EquationToken token) =>
    switch (token.operator) {
      EquationOperator.add => copy.equationBuilderAdd,
      EquationOperator.subtract => copy.equationBuilderSubtract,
      EquationOperator.multiply => copy.equationBuilderMultiply,
      EquationOperator.divide => copy.equationBuilderDivide,
      null => token.number!.toString(),
    };
