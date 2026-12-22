import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'prime_hunter_rules.dart';
import 'prime_hunter_session.dart';

class PrimeHunterScreen extends StatelessWidget {
  const PrimeHunterScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PrimeHunterStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PrimeHunterRun,
      PrimeHunterSession,
      PrimeHunterConflict
    >(
      initialSeed: initialSeed,
      title: copy.primeHunterTitle,
      introduction: copy.primeHunterIntro,
      resultTitle: copy.primeHunterResult,
      resultSummary: (copy, run) => copy.primeHunterSummary(
        run.found,
        run.misses,
        run.extra,
        run.proofs,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = PrimeHunterTier.values[index];
        return copy.primeHunterScope(tier.rounds, tier.cards, tier.ceiling);
      },
      practice: () => PrimeHunterRun(PrimeHunterDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activePrimeHunter,
        latest: store.latestPrimeHunter,
        start: (seed, tier) => store.startPrimeHunter(
          seed: seed,
          tier: PrimeHunterTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePrimeHunter(session, action, activeMs: elapsed),
        saveTime: store.savePrimeHunterTime,
        discard: store.discardPrimeHunter,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  PrimeHunterRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final marked = run.marked;
  final primes = panel.primes;
  final review = run.reviewing;
  final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
  final ask = PlayAsk(copy.primeHunterPrompt, note: copy.primeHunterRule);
  final checked = PlayAsk(
    copy.primeHunterBoardReview(
      marked.intersection(primes).length,
      primes.length,
      marked.difference(primes).length,
    ),
  );
  final columns = panel.values.length > 12 || panel.values.length == 8 ? 4 : 3;
  return PlayRound(
    ask: review ? checked : ask,
    asks: [ask, checked],
    minBoard:
        (panel.values.length / columns).ceil() * 52 +
        (large ? (review ? 330 : 190) : 130),
    // There is a proof to read.
    auto: false,
    action: FilledButton(
      onPressed: act == null ? null : () => act(PrimeHunterRun.checkAction),
      child: Text(copy.primeHunterCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => Column(
        children: [
          Expanded(
            child: PlayGrid(
              count: panel.values.length,
              columns: columns,
              maxAspect: 1.3,
              builder: (context, i) {
                final value = panel.values[i];
                final mine = marked.contains(i), prime = primes.contains(i);
                final look = !review
                    ? (mine ? PieceLook.lit : PieceLook.idle)
                    : mine
                    ? (prime ? PieceLook.right : PieceLook.wrong)
                    : prime
                    ? PieceLook.missed
                    : PieceLook.rest;
                return PlayPiece(
                  order: i,
                  look: look,
                  face: PlayTheme.of(context).face(run.round),
                  selected: review ? null : mine,
                  label: switch (look) {
                    PieceLook.lit => copy.primeHunterMarkedNumber(value),
                    PieceLook.right => copy.primeHunterFound(value),
                    PieceLook.missed => copy.primeHunterMissed(value),
                    PieceLook.wrong => copy.primeHunterExtra(value),
                    _ => copy.primeHunterNumber(value),
                  },
                  onTap: review
                      ? null
                      : () => queue(PrimeHunterRun.cardAction(i)),
                  content: (look, ink) => _Number(value, ink, look),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          if (review)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: large ? 290 : 150),
              child: SingleChildScrollView(child: _FactorReview(run: run)),
            )
          else ...[
            Text(
              copy.primeHunterFactorPrompt(panel.composite),
              textAlign: TextAlign.center,
              style: playText(context, 18, display: true),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              child: PlayPad(
                most: 440,
                face: PlayTone.plain,
                rows: [
                  [
                    for (final (i, factor) in panel.factors.indexed)
                      PadKey(
                        text: '$factor',
                        label: copy.primeHunterCandidate(factor),
                        selected: i == run.factor,
                        face: i == run.factor ? PlayTone.lit : null,
                        onTap: () => queue(PrimeHunterRun.factorAction(i)),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

/// The number; small pieces also carry their verdict in the corner.
class _Number extends StatelessWidget {
  const _Number(this.value, this.ink, this.look);

  final int value;
  final Color ink;
  final PieceLook look;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      fit: StackFit.expand,
      children: [
        PieceText('$value', color: ink, size: 44),
        if (look == PieceLook.missed)
          PositionedDirectional(
            top: 6,
            end: 6,
            child: Icon(Icons.circle_outlined, color: ink, size: 18),
          )
        else if (box.biggest.shortestSide < 64 &&
            (look == PieceLook.right || look == PieceLook.wrong))
          PositionedDirectional(
            top: 4,
            end: 4,
            child: VerdictMark(look == PieceLook.right, 1, ink, 16),
          ),
      ],
    ),
  );
}

class _FactorReview extends StatelessWidget {
  const _FactorReview({required this.run});

  final PrimeHunterRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final panel = run.panel;
    final value = panel.composite;
    final guess = run.factor == null ? null : panel.factors[run.factor!];
    final divisor = run.proved ? guess! : primeHunterFactor(value)!;
    return PlayLines([
      copy.primeHunterProof(value, divisor, value ~/ divisor),
      if (guess == null)
        copy.primeHunterNoFactor
      else if (!run.proved)
        copy.primeHunterRemainder(value, guess, value % guess),
      if (panel.values.contains(1)) copy.primeHunterOne,
      for (final index in run.marked.difference(panel.primes))
        if (primeHunterFactor(panel.values[index]) case final factor?)
          copy.primeHunterProof(
            panel.values[index],
            factor,
            panel.values[index] ~/ factor,
          ),
    ]);
  }
}
