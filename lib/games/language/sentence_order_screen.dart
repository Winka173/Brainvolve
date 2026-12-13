import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'sentence_order_rules.dart';
import 'sentence_order_session.dart';
import '../../core/design/finite_motion.dart';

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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _OrderBoard(run, submit),
        ),
      ],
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

class _OrderBoard extends StatelessWidget {
  const _OrderBoard(this.run, this.submit);

  final SentenceOrderRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    final built = run.sentence.join(' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.sentenceOrderPrompt
              : run.correct
              ? copy.languageChoiceCorrect
              : copy.languageChoiceIncorrect,
        ),
        const SizedBox(height: 8),
        // Fragments can also be dragged onto the sentence; taps still work.
        DragTarget<int>(
          onAcceptWithDetails: (d) =>
              perform(SentenceOrderRun.pieceAction(d.data))?.call(),
          builder: (context, hovering, _) => Container(
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(minHeight: 56),
            decoration: BoxDecoration(
              border: Border.all(
                color: hovering.isEmpty ? colors.outline : colors.primary,
                width: hovering.isEmpty ? 1 : 2,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                built.isEmpty
                    ? copy.sentenceOrderEmpty
                    : copy.sentenceOrderBuilt(built),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (!run.reviewing) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, piece) in puzzle.shuffled.indexed)
                if (!run.placed.contains(i))
                  Draggable<int>(
                    data: i,
                    maxSimultaneousDrags:
                        perform(SentenceOrderRun.pieceAction(i)) == null
                        ? 0
                        : 1,
                    feedback: LiftedDrag(
                      child: Chip(label: Text(copy.sentenceOrderPiece(piece))),
                    ),
                    childWhenDragging: Opacity(
                      opacity: .35,
                      child: OutlinedButton(
                        onPressed: null,
                        child: Text(copy.sentenceOrderPiece(piece)),
                      ),
                    ),
                    child: OutlinedButton(
                      onPressed: perform(SentenceOrderRun.pieceAction(i)),
                      child: Text(copy.sentenceOrderPiece(piece)),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 8),
          Text(copy.sentenceOrderHelp),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(SentenceOrderRun.undoAction),
              child: Text(copy.sentenceOrderUndo),
            ),
          ),
          FilledButton(
            onPressed: perform(SentenceOrderRun.checkAction),
            child: Text(copy.sentenceOrderCheck),
          ),
        ] else
          Text(
            copy.sentenceOrderAccepted(
              puzzle.item.orders.map((o) => o.join(' ')).join(' | '),
            ),
          ),
      ],
    );
  }
}
