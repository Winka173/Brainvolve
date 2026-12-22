import 'package:flutter/material.dart';

import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'fraction_match_rules.dart';
import 'fraction_match_session.dart';

class FractionMatchScreen extends StatelessWidget {
  const FractionMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FractionMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FractionMatchRun,
      FractionMatchSession,
      FractionMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.fractionMatchTitle,
      introduction: copy.fractionMatchIntro,
      resultTitle: copy.fractionMatchResult,
      resultSummary: (copy, run) => copy.fractionMatchSummary(
        run.hits,
        run.roundCount,
        run.matches,
        run.misses,
        run.extras,
      ),
      tierDescription: (index) {
        final tier = FractionMatchTier.values[index];
        return copy.fractionMatchScope(tier.rounds, tier.cards);
      },
      practice: () => FractionMatchRun(FractionMatchDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeFractionMatch,
        latest: store.latestFractionMatch,
        start: (seed, tier) => store.startFractionMatch(
          seed: seed,
          tier: FractionMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFractionMatch(session, action, activeMs: elapsed),
        saveTime: store.saveFractionMatchTime,
        discard: store.discardFractionMatch,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  FractionMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final marks = run.marked;
  final answers = panel.answers;
  final units = panel.target.numerator > panel.target.denominator ? 2 : 1;
  String written(FractionCard card) =>
      card.label(decimalSeparator: copy.fractionMatchDecimal);
  final target = copy.fractionMatchTarget(
    Directionality.of(context) == TextDirection.rtl
        ? '\u2066${written(panel.target)}\u2069'
        : written(panel.target),
  );
  final ask = PlayAsk(
    copy.fractionMatchPrompt,
    note: copy.fractionMatchSelected(marks.length),
  );
  final review = PlayAsk(copy.fractionMatchReview);
  final count = panel.cards.length;
  return PlayRound(
    ask: !run.reviewing
        ? ask
        : run.correct
        ? PlayAsk(copy.fractionMatchCorrect)
        : review,
    asks: [ask, PlayAsk(copy.fractionMatchCorrect), review],
    minBoard: 104 + 16 + PlayGrid.least(count) + 20,
    said: run.reviewing
        ? (run.correct ? copy.fractionMatchCorrect : copy.fractionMatchReview)
        : null,
    action: FilledButton(
      onPressed: act == null ? null : () => act(FractionMatchRun.checkAction),
      child: Text(copy.fractionMatchCheck),
    ),
    board: Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            height: 104,
            width: double.infinity,
            child: PlayStimulus(
              label: target,
              child: Builder(
                builder: (context) => _Value(
                  target,
                  panel.target,
                  units,
                  PlayTheme.of(context).ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: PlayGrid(
            count: count,
            maxAspect: .9,
            builder: (context, index) {
              final marked = marks.contains(index);
              final fits = answers.contains(index);
              final base = copy.fractionMatchCard(
                index + 1,
                written(panel.cards[index]),
              );
              final look = !run.reviewing
                  ? (marked ? PieceLook.lit : PieceLook.idle)
                  : marked
                  ? (fits ? PieceLook.right : PieceLook.wrong)
                  : fits
                  ? PieceLook.answer
                  : PieceLook.rest;
              return PlayPiece(
                key: ValueKey('pick-$index'),
                order: index,
                face: PlayTheme.of(context).face(run.round),
                look: look,
                selected: run.reviewing ? null : marked,
                label: switch (look) {
                  PieceLook.idle => base,
                  PieceLook.lit => copy.fractionMatchMarked(base),
                  PieceLook.right => copy.fractionMatchFound(base),
                  PieceLook.answer => copy.fractionMatchMissed(base),
                  PieceLook.wrong => copy.fractionMatchExtra(base),
                  _ => copy.fractionMatchDifferent(base),
                },
                onTap: act == null || run.reviewing
                    ? null
                    : () => act('$index'),
                content: (look, ink) => PieceSeal(
                  look: look,
                  child: Padding(
                    // Clear of the seal.
                    padding: look == PieceLook.idle || look == PieceLook.rest
                        ? const EdgeInsets.fromLTRB(10, 5, 10, 7)
                        : const EdgeInsetsDirectional.fromSTEB(8, 10, 22, 7),
                    child: _Value(
                      written(panel.cards[index]),
                      panel.cards[index],
                      units,
                      ink,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// A value in figures over the same value as a bar.
class _Value extends StatelessWidget {
  const _Value(this.text, this.card, this.units, this.ink);

  final String text;
  final FractionCard card;
  final int units;
  final Color ink;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(flex: 5, child: FigureText(text, ink, size: 38)),
      Expanded(
        flex: 2,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 22, maxWidth: 220),
          child: CustomPaint(
            size: Size.infinite,
            painter: _FractionBars(
              card.numerator,
              card.denominator,
              units,
              ink,
              ink.withValues(alpha: .6),
              ink.withValues(alpha: .1),
            ),
          ),
        ),
      ),
    ],
  );
}

class _FractionBars extends CustomPainter {
  const _FractionBars(
    this.numerator,
    this.denominator,
    this.units,
    this.fill,
    this.line,
    this.empty,
  );

  final int numerator;
  final int denominator;
  final int units;
  final Color fill;
  final Color line;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 4.0;
    final breadth = (size.width - gap * (units - 1)) / units;
    final outline = Paint()
      ..color = line
      ..strokeWidth = 0.75
      ..style = PaintingStyle.stroke;
    for (var unit = 0; unit < units; unit++) {
      final left = unit * (breadth + gap);
      final amount = (numerator - unit * denominator).clamp(0, denominator);
      final area = Rect.fromLTWH(left, 1, breadth, size.height - 2);
      final rounded = RRect.fromRectAndRadius(area, const Radius.circular(2));
      canvas.drawRRect(rounded, Paint()..color = empty);
      canvas.save();
      canvas.clipRRect(rounded);
      canvas.drawRect(
        Rect.fromLTWH(left, 1, breadth * amount / denominator, size.height - 2),
        Paint()..color = fill,
      );
      if (denominator <= 16) {
        for (var part = 1; part < denominator; part++) {
          final x = left + part * breadth / denominator;
          canvas.drawLine(Offset(x, 1), Offset(x, size.height - 1), outline);
        }
      }
      canvas.restore();
      canvas.drawRRect(rounded, outline);
    }
  }

  @override
  bool shouldRepaint(_FractionBars previous) =>
      previous.numerator != numerator ||
      previous.denominator != denominator ||
      previous.units != units ||
      previous.fill != fill ||
      previous.line != line ||
      previous.empty != empty;
}
