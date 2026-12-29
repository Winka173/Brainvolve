import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'quick_match_rules.dart';
import 'quick_match_session.dart';

class QuickMatchScreen extends StatelessWidget {
  const QuickMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final QuickMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      QuickMatchRun,
      QuickMatchSession,
      QuickMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.quickMatchTitle,
      introduction: copy.quickMatchIntro,
      resultTitle: copy.quickMatchResult,
      resultSummary: (copy, run) => [
        copy.choiceCorrectCount(run.hits, run.roundCount),
        if (run.medianMs case final median?)
          copy.quickMatchMedian(median, run.samples.length)
        else
          copy.quickMatchNoTiming,
      ].join('\n'),
      tierDescription: (index) {
        final tier = QuickMatchTier.values[index];
        return copy.quickMatchScope(tier.rounds, tier.options);
      },
      practice: () => QuickMatchRun(const QuickMatchDeck.practice()),
      playRound: _play,
      responseAction: QuickMatchRun.withLatency,
      actions: (
        active: store.activeQuickMatch,
        latest: store.latestQuickMatch,
        start: (seed, tier) => store.startQuickMatch(
          seed: seed,
          tier: QuickMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveQuickMatch(session, action, activeMs: elapsed),
        saveTime: store.saveQuickMatchTime,
        discard: store.discardQuickMatch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  QuickMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  String describe(SymbolPair pair) => copy.quickMatchPair(
    copy.quickMatchSymbol(pair.$1.name),
    copy.quickMatchSymbol(pair.$2.name),
  );
  final count = puzzle.options.length;
  return PlayRound(
    ask: PlayAsk.tight(context)
        ? PlayAsk(copy.quickMatchPrompt, brief: true)
        : PlayAsk(copy.quickMatchPrompt, note: copy.quickMatchOrderHint),
    minBoard: 200 + (count / 2).ceil() * 60,
    hold: 480,
    said: !run.reviewing
        ? null
        : run.correct
        ? copy.quickMatchCorrect(puzzle.answerIndex + 1)
        : copy.quickMatchWrong(run.selection! + 1, puzzle.answerIndex + 1),
    board: PlayStream(
      item: run.round,
      cue: CuePiece(aspect: 1.9, child: _Symbols(puzzle.cue, PlayTone.onFace)),
      cueLabel: copy.quickMatchCue(describe(puzzle.cue)),
      count: count,
      columns:
          count == 4 || (count == 6 && MediaQuery.sizeOf(context).width < 480)
          ? 2
          : 3,
      face: PlayTheme.of(context).face(run.round),
      option: (i) =>
          (look, ink) => _Symbols(puzzle.options[i], ink),
      optionLabel: (i) =>
          copy.quickMatchOption(i + 1, describe(puzzle.options[i])),
      look: (i) =>
          gradedLook(i, answer: puzzle.answerIndex, chosen: run.selection),
      settles: run.selection,
      busy: act == null,
      onAnswer: run.reviewing ? null : (i) => act?.call('$i'),
    ),
  );
}

class _Symbols extends StatelessWidget {
  const _Symbols(this.pair, this.ink);

  final SymbolPair pair;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: FittedBox(
      child: Row(
        spacing: 14,
        children: [
          Icon(_icon(pair.$1), color: ink, size: 60),
          Icon(_icon(pair.$2), color: ink, size: 60),
        ],
      ),
    ),
  );

  static IconData _icon(MatchSymbol symbol) => switch (symbol) {
    MatchSymbol.star => Icons.star_rounded,
    MatchSymbol.leaf => Icons.eco,
    MatchSymbol.diamond => Icons.diamond_outlined,
    MatchSymbol.bolt => Icons.bolt,
    MatchSymbol.moon => Icons.nightlight_round,
    MatchSymbol.ring => Icons.circle_outlined,
    MatchSymbol.flag => Icons.flag_outlined,
    MatchSymbol.flower => Icons.local_florist,
  };
}
