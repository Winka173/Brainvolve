import 'package:flutter/material.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'sentence_order_rules.dart';
import 'sentence_order_session.dart';
import '../framework/play/play.dart';
import 'word_answer_round.dart';

class SentenceOrderScreen extends StatelessWidget {
  const SentenceOrderScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SentenceOrderStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SentenceOrderRun,
      SentenceOrderSession,
      SentenceOrderConflict
    >(
      initialSeed: initialSeed,
      title: copy.sentenceOrderTitle,
      introduction: copy.sentenceOrderIntro,
      resultTitle: copy.sentenceOrderResult,
      resultSummary: (copy, run) =>
          copy.sentenceOrderSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) =>
          copy.sentenceOrderScope(SentenceOrderTier.values[index].rounds),
      practice: SentenceOrderRun.practice,
      playRound: (context, run, act) => run.language == null
          ? contentLanguageRound(context, act)
          : _play(context, run, act),
      actions: (
        active: store.activeSentenceOrder,
        latest: store.latestSentenceOrder,
        start: (seed, tier) => store.startSentenceOrder(
          seed: seed,
          tier: SentenceOrderTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSentenceOrder(session, action, activeMs: elapsed),
        saveTime: store.saveSentenceOrderTime,
        discard: store.discardSentenceOrder,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  SentenceOrderRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final puzzle = run.puzzle;
  final review = run.reviewing;
  final built = run.sentence.join(' ');
  final accepted = copy.sentenceOrderAccepted(
    puzzle.item.orders.map((order) => order.join(' ')).join(' | '),
  );
  final ask = PlayAsk(
    copy.sentenceOrderPrompt,
    note: run.exhausted ? copy.spatialGridLimit : copy.sentenceOrderHelp,
    brief: PlayAsk.tight(context),
  );
  final wrong = PlayAsk(
    copy.sentenceOrderPrompt,
    note: accepted,
    brief: ask.brief,
  );
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: [ask, wrong],
    said: !review
        ? null
        : run.correct
        ? copy.languageChoiceCorrect
        : '${copy.languageChoiceIncorrect} $accepted',
    minBoard: 300,
    hold: 1300,
    action: FilledButton(
      onPressed: act != null && run.canApply(SentenceOrderRun.checkAction)
          ? () => act(SentenceOrderRun.checkAction)
          : null,
      child: Text(copy.sentenceOrderCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: act != null && run.canApply(SentenceOrderRun.undoAction)
            ? () => act(SentenceOrderRun.undoAction)
            : null,
        child: Text(copy.sentenceOrderUndo, textAlign: TextAlign.center),
      ),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => PlaySlots.line(
        boardLabel: built.isEmpty
            ? copy.sentenceOrderEmpty
            : copy.sentenceOrderBuilt(built),
        at: run.placed,
        face: PlayTheme.of(context).face(run.round),
        look: review
            ? (_) => run.correct ? PieceLook.right : PieceLook.wrong
            : null,
        // A placed fragment comes back with Undo, the last one first.
        onPiece: review
            ? null
            : (i) => queue(
                run.placed.lastOrNull == i
                    ? SentenceOrderRun.undoAction
                    : SentenceOrderRun.pieceAction(i),
              ),
        pieces: [
          for (final piece in puzzle.shuffled)
            SlotPiece(
              text: copy.sentenceOrderPiece(piece),
              label: copy.sentenceOrderPiece(piece),
            ),
        ],
      ),
    ),
  );
}
