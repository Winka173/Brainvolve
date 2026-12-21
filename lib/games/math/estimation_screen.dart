import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'estimation_rules.dart';
import 'estimation_session.dart';

class EstimationScreen extends StatelessWidget {
  const EstimationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final EstimationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      EstimationRun,
      EstimationSession,
      EstimationConflict
    >(
      initialSeed: initialSeed,
      title: copy.estimationTitle,
      introduction: copy.estimationIntro,
      resultTitle: copy.estimationResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = EstimationTier.values[index];
        return copy.estimationScope(tier.rounds, tier.choices, tier.operations);
      },
      practice: () => EstimationRun(EstimationDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeEstimation,
        latest: store.latestEstimation,
        start: (seed, tier) => store.startEstimation(
          seed: seed,
          tier: EstimationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveEstimation(session, action, activeMs: elapsed),
        saveTime: store.saveEstimationTime,
        discard: store.discardEstimation,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  EstimationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final integer = NumberFormat.decimalPattern(copy.localeName);
  final question = run.question;
  final a = integer.format(question.left);
  final b = integer.format(question.right);
  final symbol = question.operation.symbol;
  return [
    ChoiceHeading(copy.estimationPrompt),
    const SizedBox(height: 8),
    Semantics(
      container: true,
      excludeSemantics: true,
      label: copy.estimationExpression(a, symbol, b),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          border: Border.all(color: colors.primary),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            '$a $symbol $b',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.onPrimaryContainer,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
    const SizedBox(height: 10),
    if (run.reviewing)
      _Review(run: run, integer: integer)
    else
      Text(copy.estimationUnit(integer.format(question.unit))),
    const SizedBox(height: 8),
    LayoutBuilder(
      builder: (context, limits) {
        final columns = limits.maxWidth >= 420 ? 3 : 2;
        final width = (limits.maxWidth - (columns - 1) * 7) / columns;
        return Wrap(
          spacing: 7,
          runSpacing: 5,
          children: [
            for (final (index, value) in question.options.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == question.answerIndex,
                chosen: index == run.selected,
                child: SizedBox(
                  width: width,
                  child: _Choice(
                    run: run,
                    index: index,
                    label: integer.format(value),
                    act: act,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  ];
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.label,
    required this.act,
  });

  final EstimationRun run;
  final int index;
  final String label;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final closest = run.reviewing && index == run.question.answerIndex;
    final selected = index == run.selected;
    final (background, foreground, outline, icon) = switch ((
      closest,
      selected,
    )) {
      (true, _) => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        colors.primary,
        CandyIcons.check,
      ),
      (false, true) => (
        colors.errorContainer,
        colors.onErrorContainer,
        colors.error,
        CandyIcons.cross,
      ),
      _ => (
        colors.surfaceContainerLowest,
        colors.onSurface,
        colors.outline,
        null,
      ),
    };
    final meaning = closest
        ? copy.estimationOptionClosest(label)
        : selected
        ? copy.estimationOptionSelected(label)
        : copy.estimationOption(label);
    return OutlinedButton(
      onPressed: run.reviewing || act == null ? null : () => act!('$index'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(84, 48),
        backgroundColor: background,
        disabledBackgroundColor: background,
        foregroundColor: foreground,
        disabledForegroundColor: foreground,
        side: BorderSide(color: outline, width: icon == null ? 1 : 2),
      ),
      child: Semantics(
        label: meaning,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label)),
            if (icon != null) ...[
              const SizedBox(width: 5),
              Icon(icon, size: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.run, required this.integer});

  final EstimationRun run;
  final NumberFormat integer;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final question = run.question;
    final exact = question.exact;
    final actual = exact.numerator.toDouble() / exact.denominator.toDouble();
    final answer = question.options[question.answerIndex];
    final String displayedExact;
    if (exact.denominator == BigInt.one) {
      displayedExact = integer.format(exact.numerator.toInt());
    } else {
      final decimal = NumberFormat.decimalPatternDigits(
        locale: copy.localeName,
        decimalDigits: 2,
      ).format(actual);
      displayedExact = BigInt.from(100) % exact.denominator == BigInt.zero
          ? copy.estimationTerminatingExact(exact.toString(), decimal)
          : copy.estimationMixedExact(exact.toString(), decimal);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.estimationClosest(integer.format(answer)),
          style: theme.textTheme.titleMedium,
        ),
        Text(copy.estimationExact(displayedExact)),
        if (!run.correct)
          Text(
            copy.estimationPicked(
              integer.format(question.options[run.selected!]),
            ),
          ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: SizedBox(
            height: 42,
            child: CustomPaint(
              painter: _EstimateLine(
                values: question.options,
                exact: actual,
                best: answer,
                line: colors.outline,
                nearColor: colors.primary,
                exactColor: colors.tertiary,
              ),
            ),
          ),
        ),
        Text(copy.estimationLegend, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _EstimateLine extends CustomPainter {
  const _EstimateLine({
    required this.values,
    required this.exact,
    required this.best,
    required this.line,
    required this.nearColor,
    required this.exactColor,
  });

  final List<int> values;
  final double exact;
  final int best;
  final Color line;
  final Color nearColor;
  final Color exactColor;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 8.0;
    final middle = size.height / 2;
    final range = <num>[...values, exact];
    final minimum = range.reduce(math.min);
    final maximum = range.reduce(math.max);
    double locate(num value) =>
        padding +
        (size.width - 2 * padding) * (value - minimum) / (maximum - minimum);
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(padding, middle),
      Offset(size.width - padding, middle),
      stroke,
    );
    for (final number in values) {
      final x = locate(number);
      canvas.drawLine(Offset(x, middle - 4), Offset(x, middle + 4), stroke);
    }
    canvas.drawCircle(
      Offset(locate(best), middle),
      5,
      Paint()
        ..color = nearColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    final x = locate(exact);
    final diamond = Path()
      ..moveTo(x, middle - 17)
      ..lineTo(x + 4, middle - 12)
      ..lineTo(x, middle - 7)
      ..lineTo(x - 4, middle - 12)
      ..close();
    canvas.drawPath(diamond, Paint()..color = exactColor);
  }

  @override
  bool shouldRepaint(_EstimateLine oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.exact != exact ||
      oldDelegate.best != best ||
      oldDelegate.line != line ||
      oldDelegate.nearColor != nearColor ||
      oldDelegate.exactColor != exactColor;
}
