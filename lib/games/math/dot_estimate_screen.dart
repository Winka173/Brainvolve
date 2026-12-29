import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../framework/flash_then_hide.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'dot_estimate_rules.dart';
import 'dot_estimate_session.dart';
import 'quick_choice.dart';

class DotEstimateScreen extends StatelessWidget {
  const DotEstimateScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DotEstimateStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DotEstimateRun,
      DotEstimateSession,
      DotEstimateConflict
    >(
      initialSeed: initialSeed,
      title: copy.dotEstimateTitle,
      introduction: copy.dotEstimateIntro,
      resultTitle: copy.dotEstimateResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = DotEstimateTier.values[index];
        return copy.dotEstimateScope(
          tier.rounds,
          tier.least,
          tier.most,
          (tier.showMs / 1000).toStringAsFixed(1),
        );
      },
      practice: () => QuickChoiceRun(DotEstimateDeck.practice().questions),
      playRound: _play,
      actions: (
        active: store.activeDotEstimate,
        latest: store.latestDotEstimate,
        start: (seed, tier) => store.startDotEstimate(
          seed: seed,
          tier: DotEstimateTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDotEstimate(session, action, activeMs: elapsed),
        saveTime: store.saveDotEstimateTime,
        discard: store.discardDotEstimate,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  QuickChoiceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return pickRound(
    context,
    ask: PlayAsk(copy.dotEstimatePrompt),
    right: PlayAsk(copy.quickChoiceRight),
    wrong: PlayAsk(copy.quickChoiceWrong),
    said: copy.dotEstimateShown(puzzle.data.length - 1),
    board: PlayPick(
      run: run,
      buffered: false,
      send: act,
      count: puzzle.optionCount,
      answer: puzzle.answerIndex,
      selected: run.selected,
      label: (index) => puzzle.options[index],
      content: (index, ink) => FigureText(puzzle.options[index], ink),
      share: .56,
      stimulus: PlayStimulus(
        aspect: 1.15,
        least: 200,
        child: _Dots(
          key: ValueKey('dots-${run.round}'),
          cells: puzzle.data.skip(1).toList(),
          showMs: puzzle.data.first,
          reveal: run.reviewing,
        ),
      ),
    ),
  );
}

/// The dots show for [showMs], then a cover hides them until the answer.
class _Dots extends StatelessWidget {
  const _Dots({
    super.key,
    required this.cells,
    required this.showMs,
    required this.reveal,
  });

  final List<int> cells;
  final int showMs;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final ink = PlayTheme.of(context).ink;
    Widget said(String label, Widget child) => Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: SizedBox.expand(child: child),
    );
    return FlashThenHide(
      showMs: showMs,
      reveal: reveal,
      shown: said(
        copy.dotEstimateShown(cells.length),
        CustomPaint(painter: _DotPainter(cells, ink)),
      ),
      hidden: said(
        copy.dotEstimateHidden,
        FigureText('?', ink.withValues(alpha: .62), size: 72),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.cells, this.ink);

  final List<int> cells;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    // No motion, since every millisecond of viewing time counts.
    final step = size.shortestSide / 20;
    final origin = Offset(
      (size.width - step * 20) / 2,
      (size.height - step * 20) / 2,
    );
    for (final c in cells) {
      canvas.drawCircle(
        origin + Offset((c % 20 + .5) * step, (c ~/ 20 + .5) * step),
        step * .4,
        Paint()..color = ink,
      );
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.cells != cells || old.ink != ink;
}
