import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  FractionMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final marks = run.marked;
  final answers = run.reviewing ? panel.answers : const <int>{};
  final units = panel.target.numerator > panel.target.denominator ? 2 : 1;
  return [
    ChoiceHeading(copy.fractionMatchPrompt),
    const SizedBox(height: 8),
    _Target(value: panel.target, units: units),
    const SizedBox(height: 11),
    if (run.reviewing) ...[
      Text(run.correct ? copy.fractionMatchCorrect : copy.fractionMatchReview),
      const SizedBox(height: 7),
    ],
    LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth >= 405 ? 3 : 2;
        final width = (limits.maxWidth - 6 * (columns - 1)) / columns;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (index, card) in panel.cards.indexed)
              SizedBox(
                width: width,
                height: 77,
                child: _Option(
                  index: index + 1,
                  value: card,
                  units: units,
                  status: _status(
                    run.reviewing,
                    marks.contains(index),
                    answers.contains(index),
                  ),
                  onPressed: act == null || run.reviewing
                      ? null
                      : () => act('$index'),
                ),
              ),
          ],
        );
      },
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 10),
      Text(copy.fractionMatchSelected(marks.length)),
      const SizedBox(height: 7),
      FilledButton(
        onPressed: act == null ? null : () => act(FractionMatchRun.checkAction),
        child: Text(copy.fractionMatchCheck),
      ),
    ],
  ];
}

class _Target extends StatelessWidget {
  const _Target({required this.value, required this.units});

  final FractionCard value;
  final int units;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final caption = copy.fractionMatchTarget(
      value.label(decimalSeparator: copy.fractionMatchDecimal),
    );
    return Semantics(
      container: true,
      label: caption,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          border: Border.all(color: colors.primary),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 7),
              _Bars(card: value, units: units),
            ],
          ),
        ),
      ),
    );
  }
}

enum _OptionStatus { normal, selected, hit, missed, extra, other }

_OptionStatus _status(bool reviewing, bool marked, bool answer) =>
    switch ((reviewing, marked, answer)) {
      (false, false, _) => _OptionStatus.normal,
      (false, true, _) => _OptionStatus.selected,
      (true, true, true) => _OptionStatus.hit,
      (true, false, true) => _OptionStatus.missed,
      (true, true, false) => _OptionStatus.extra,
      (true, false, false) => _OptionStatus.other,
    };

class _Option extends StatelessWidget {
  const _Option({
    required this.index,
    required this.value,
    required this.units,
    required this.status,
    required this.onPressed,
  });

  final int index;
  final FractionCard value;
  final int units;
  final _OptionStatus status;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final written = value.label(decimalSeparator: copy.fractionMatchDecimal);
    final base = copy.fractionMatchCard(index, written);
    final (label, background, border, ink, icon) = switch (status) {
      _OptionStatus.normal => (
        base,
        colors.surfaceContainerLowest,
        colors.outline,
        colors.onSurface,
        null,
      ),
      _OptionStatus.selected => (
        copy.fractionMatchMarked(base),
        colors.primaryContainer,
        colors.primary,
        colors.onPrimaryContainer,
        CandyIcons.check,
      ),
      _OptionStatus.hit => (
        copy.fractionMatchFound(base),
        colors.tertiaryContainer,
        colors.tertiary,
        colors.onTertiaryContainer,
        CandyIcons.check,
      ),
      _OptionStatus.missed => (
        copy.fractionMatchMissed(base),
        colors.errorContainer,
        colors.error,
        colors.onErrorContainer,
        Icons.remove_rounded,
      ),
      _OptionStatus.extra => (
        copy.fractionMatchExtra(base),
        colors.errorContainer,
        colors.error,
        colors.onErrorContainer,
        CandyIcons.cross,
      ),
      _OptionStatus.other => (
        copy.fractionMatchDifferent(base),
        colors.surfaceContainerLowest,
        colors.outline,
        colors.onSurface,
        null,
      ),
    };
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          padding: const EdgeInsets.all(6),
          backgroundColor: background,
          disabledBackgroundColor: background,
          foregroundColor: ink,
          disabledForegroundColor: ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: BorderSide(color: border, width: icon == null ? 1 : 2),
        ),
        child: Semantics(
          label: label,
          excludeSemantics: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(written, style: theme.textTheme.titleMedium),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _Bars(card: value, units: units),
                ],
              ),
              if (icon != null)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Icon(icon, size: 15, color: ink),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.card, required this.units});

  final FractionCard card;
  final int units;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 104,
      height: 12,
      child: CustomPaint(
        painter: _FractionBars(
          card.numerator,
          card.denominator,
          units,
          colors.primary,
          colors.outline,
          colors.surfaceContainerHighest,
        ),
      ),
    );
  }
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
