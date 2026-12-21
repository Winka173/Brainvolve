import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  PrimeHunterRun run,
  ValueChanged<String>? act,
) {
  if (run.reviewing) return _panel(context, run);
  return [
    BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _panel(context, run, queue),
      ),
    ),
  ];
}

List<Widget> _panel(
  BuildContext context,
  PrimeHunterRun run, [
  ValueChanged<String>? act,
]) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final marked = run.marked;
  final found = run.reviewing ? panel.primes : const <int>{};
  return [
    ChoiceHeading(copy.primeHunterPrompt),
    const SizedBox(height: 5),
    Text(
      run.reviewing
          ? copy.primeHunterBoardReview(
              marked.intersection(found).length,
              found.length,
              marked.difference(found).length,
            )
          : copy.primeHunterRule,
    ),
    const SizedBox(height: 9),
    LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth >= 436 ? 4 : 3;
        final width = (limits.maxWidth - 6 * (columns - 1)) / columns;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (index, value) in panel.values.indexed)
              SizedBox(
                width: width,
                child: _NumberCard(
                  value: value,
                  composite: value == panel.composite,
                  marked: marked.contains(index),
                  review: run.reviewing,
                  isPrime: found.contains(index),
                  onPressed: act == null || run.reviewing
                      ? null
                      : () => act(PrimeHunterRun.cardAction(index)),
                ),
              ),
          ],
        );
      },
    ),
    const SizedBox(height: 12),
    if (run.reviewing)
      _FactorReview(run: run)
    else ...[
      Text(copy.primeHunterMarked(marked.length)),
      const SizedBox(height: 10),
      ChoiceHeading(copy.primeHunterFactorPrompt(panel.composite)),
      const SizedBox(height: 5),
      Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          for (final (index, factor) in panel.factors.indexed)
            ChoiceChip(
              label: Semantics(
                label: copy.primeHunterCandidate(factor),
                excludeSemantics: true,
                child: Text('$factor'),
              ),
              selected: index == run.factor,
              onSelected: act == null
                  ? null
                  : (_) => act(PrimeHunterRun.factorAction(index)),
            ),
        ],
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: act == null ? null : () => act(PrimeHunterRun.checkAction),
        child: Text(copy.primeHunterCheck),
      ),
    ],
  ];
}

class _NumberCard extends StatelessWidget {
  const _NumberCard({
    required this.value,
    required this.composite,
    required this.marked,
    required this.review,
    required this.isPrime,
    required this.onPressed,
  });

  final int value;
  final bool composite;
  final bool marked;
  final bool review;
  final bool isPrime;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final copy = AppLocalizations.of(context);
    final plain = copy.primeHunterNumber(value);
    final (label, icon, background, foreground) = switch ((
      review,
      marked,
      isPrime,
    )) {
      (false, true, _) => (
        copy.primeHunterMarkedNumber(value),
        CandyIcons.check,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      (false, false, _) => (
        plain,
        null,
        colors.surfaceContainer,
        colors.onSurface,
      ),
      (true, true, true) => (
        copy.primeHunterFound(value),
        CandyIcons.check,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      (true, false, true) => (
        copy.primeHunterMissed(value),
        Icons.circle_outlined,
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      (true, true, false) => (
        copy.primeHunterExtra(value),
        CandyIcons.cross,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      (true, false, false) => (
        plain,
        null,
        colors.surfaceContainer,
        colors.onSurface,
      ),
    };
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 3)],
          Flexible(
            child: Text(
              '$value',
              style: theme.textTheme.titleMedium?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: composite ? BorderSide(color: colors.outline) : BorderSide.none,
    );
    final content = Semantics(
      label: label,
      selected: !review && marked,
      excludeSemantics: true,
      child: IconTheme(
        data: IconThemeData(color: foreground),
        child: body,
      ),
    );
    if (review) {
      return Material(color: background, shape: shape, child: content);
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        side: shape.side,
        shape: shape,
      ),
      child: content,
    );
  }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.primeHunterProof(value, divisor, value ~/ divisor)),
        if (guess == null)
          Text(copy.primeHunterNoFactor)
        else if (!run.proved)
          Text(copy.primeHunterRemainder(value, guess, value % guess)),
        if (panel.values.contains(1)) Text(copy.primeHunterOne),
        if (run.marked.difference(panel.primes).isNotEmpty)
          for (final index in run.marked.difference(panel.primes))
            if (primeHunterFactor(panel.values[index]) case final factor?)
              Text(
                copy.primeHunterProof(
                  panel.values[index],
                  factor,
                  panel.values[index] ~/ factor,
                ),
              ),
      ],
    );
  }
}
