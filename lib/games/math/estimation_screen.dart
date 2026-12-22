import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  EstimationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final integer = NumberFormat.decimalPattern(copy.localeName);
  final question = run.question;
  final a = integer.format(question.left);
  final b = integer.format(question.right);
  final symbol = question.operation.symbol;
  final ask = PlayAsk(
    copy.estimationPrompt,
    note: copy.estimationUnit(integer.format(question.unit)),
  );
  final exact = question.exact;
  final actual = exact.numerator.toDouble() / exact.denominator.toDouble();
  final best = question.options[question.answerIndex];
  final review = PlayAsk(
    copy.estimationClosest(integer.format(best)),
    note: copy.estimationExact(_exact(copy, question, integer, actual)),
  );
  final pick = PlayPick(
    run: run,
    count: question.options.length,
    answer: question.answerIndex,
    selected: run.selected,
    send: act,
    label: (index) {
      final value = integer.format(question.options[index]);
      return run.reviewing && index == question.answerIndex
          ? copy.estimationOptionClosest(value)
          : index == run.selected
          ? copy.estimationOptionSelected(value)
          : copy.estimationOption(value);
    },
    content: (index, ink) => PieceText(
      integer.format(question.options[index]),
      color: ink,
      direction: TextDirection.ltr,
    ),
    minAspect: .4,
    maxAspect: .6,
    pad: 0,
    share: .44,
    stimulus: PlayStimulus(
      least: 150,
      aspect: 1.7,
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Semantics(
              container: true,
              excludeSemantics: true,
              label: copy.estimationExpression(a, symbol, b),
              child: PieceText(
                '$a $symbol $b'.replaceAll(' ', '\u00a0'),
                color: PlayTheme.of(context).ink,
                size: 46,
                direction: TextDirection.ltr,
              ),
            ),
          ),
          // The line of all estimates keeps its place while playing.
          Expanded(
            flex: 2,
            child: Semantics(
              label: run.reviewing ? copy.estimationLegend : null,
              child: CustomPaint(
                size: Size.infinite,
                painter: _EstimateLine(
                  values: question.options,
                  exact: run.reviewing ? actual : null,
                  best: best,
                  line: PlayTheme.of(context).ink,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  return PlayRound(
    ask: run.reviewing ? review : ask,
    asks: [ask, review],
    said: run.reviewing
        ? saidVerdict(context, run.correct, '${review.title}. ${review.note}')
        : null,
    minBoard: pick.least(context),
    hold: 1800,
    board: pick,
  );
}

String _exact(
  AppLocalizations copy,
  EstimateQuestion question,
  NumberFormat integer,
  double actual,
) {
  final exact = question.exact;
  if (exact.denominator == BigInt.one) {
    return integer.format(exact.numerator.toInt());
  }
  final decimal = NumberFormat.decimalPatternDigits(
    locale: copy.localeName,
    decimalDigits: 2,
  ).format(actual);
  return BigInt.from(100) % exact.denominator == BigInt.zero
      ? copy.estimationTerminatingExact(exact.toString(), decimal)
      : copy.estimationMixedExact(exact.toString(), decimal);
}

/// The estimates on a number line. Once judged, a diamond over it marks the
/// exact value and a ring the closest estimate.
class _EstimateLine extends CustomPainter {
  const _EstimateLine({
    required this.values,
    required this.exact,
    required this.best,
    required this.line,
  });

  final List<int> values;
  final double? exact;
  final int best;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 22.0;
    final middle = size.height * .62;
    final minimum = values.reduce(math.min);
    final maximum = values.reduce(math.max);
    double locate(num value) =>
        (padding +
                (size.width - 2 * padding) *
                    (value - minimum) /
                    (maximum - minimum))
            .clamp(8, size.width - 8);
    final stroke = Paint()
      ..color = line
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    canvas.drawLine(Offset(6, middle), Offset(size.width - 6, middle), stroke);
    for (final number in values) {
      final x = locate(number);
      canvas.drawLine(Offset(x, middle - 8), Offset(x, middle + 8), stroke);
    }
    final exact = this.exact;
    if (exact == null) return;
    canvas
      ..drawCircle(
        Offset(locate(best), middle),
        11,
        Paint()..color = PlayTone.right,
      )
      ..drawCircle(
        Offset(locate(best), middle),
        11,
        Paint()
          ..color = PlayTone.onVerdict
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke,
      );
    final x = locate(exact);
    canvas.drawPath(
      Path()
        ..moveTo(x, middle - 34)
        ..lineTo(x + 9, middle - 24)
        ..lineTo(x, middle - 13)
        ..lineTo(x - 9, middle - 24)
        ..close(),
      Paint()..color = line,
    );
  }

  @override
  bool shouldRepaint(_EstimateLine old) =>
      old.values != values || old.exact != exact || old.line != line;
}
