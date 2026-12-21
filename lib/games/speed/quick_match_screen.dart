import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  QuickMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  String describe(SymbolPair pair) => copy.quickMatchPair(
    copy.quickMatchSymbol(pair.$1.name),
    copy.quickMatchSymbol(pair.$2.name),
  );
  return [
    ChoiceHeading(copy.quickMatchPrompt),
    const SizedBox(height: 8),
    Text(copy.quickMatchOrderHint),
    const SizedBox(height: 14),
    Semantics(
      label: copy.quickMatchCue(describe(puzzle.cue)),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: SizedBox(
          height: 82,
          child: _Symbols(
            pair: puzzle.cue,
            ink: colors.onPrimaryContainer,
            size: 36,
          ),
        ),
      ),
    ),
    const SizedBox(height: 16),
    LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final count = puzzle.options.length;
        final columns = count == 4 || (count == 6 && constraints.maxWidth < 390)
            ? 2
            : 3;
        final width = ((constraints.maxWidth - gap * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (index, pair) in puzzle.options.indexed)
              SizedBox(
                width: width,
                height: 64,
                child: _option(
                  context,
                  copy.quickMatchOption(index + 1, describe(pair)),
                  pair,
                  index,
                  run,
                  act,
                ),
              ),
          ],
        );
      },
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          run.correct
              ? copy.quickMatchCorrect(puzzle.answerIndex + 1)
              : copy.quickMatchWrong(
                  run.selection! + 1,
                  puzzle.answerIndex + 1,
                ),
        ),
      ),
    ],
  ];
}

Widget _option(
  BuildContext context,
  String label,
  SymbolPair pair,
  int index,
  QuickMatchRun run,
  ValueChanged<String>? act,
) {
  final colors = Theme.of(context).colorScheme;
  final right = run.reviewing && index == run.puzzle.answerIndex;
  final wrong = run.reviewing && index == run.selection && !right;
  final fill = right
      ? colors.primaryContainer
      : wrong
      ? colors.errorContainer
      : colors.surfaceContainerLow;
  final ink = right
      ? colors.onPrimaryContainer
      : wrong
      ? colors.onErrorContainer
      : colors.onSurface;
  final choose = act == null ? null : () => act(index.toString());
  return Semantics(
    label: label,
    button: true,
    enabled: choose != null,
    onTap: choose,
    excludeSemantics: true,
    child: OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(4),
        backgroundColor: fill,
        disabledBackgroundColor: fill,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Symbols(pair: pair, ink: ink, size: 27),
          if (right || wrong)
            Positioned(
              top: 1,
              right: 1,
              child: Icon(
                right ? CandyIcons.check : CandyIcons.cross,
                color: ink,
                size: 15,
              ),
            ),
        ],
      ),
    ),
  );
}

class _Symbols extends StatelessWidget {
  const _Symbols({required this.pair, required this.ink, required this.size});

  final SymbolPair pair;
  final Color ink;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 14,
    children: [
      Icon(_icon(pair.$1), color: ink, size: size),
      Icon(_icon(pair.$2), color: ink, size: size),
    ],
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
