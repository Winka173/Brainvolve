import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'balance_logic_rules.dart';
import 'balance_logic_session.dart';

class BalanceLogicScreen extends StatelessWidget {
  const BalanceLogicScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BalanceLogicStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BalanceLogicRun,
      BalanceLogicSession,
      BalanceLogicConflict
    >(
      initialSeed: initialSeed,
      title: copy.balanceLogicTitle,
      introduction: copy.balanceLogicIntro,
      resultTitle: copy.balanceLogicResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BalanceLogicTier.values[index];
        return copy.balanceLogicScope(
          tier.rounds,
          tier.symbols,
          tier.maxWeight,
        );
      },
      practice: () => BalanceLogicRun(const BalanceLogicDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeBalanceLogic,
        latest: store.latestBalanceLogic,
        start: (seed, tier) => store.startBalanceLogic(
          seed: seed,
          tier: BalanceLogicTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBalanceLogic(session, action, activeMs: elapsed),
        saveTime: store.saveBalanceLogicTime,
        discard: store.discardBalanceLogic,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  BalanceLogicRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  return [
    ChoiceHeading(copy.balanceLogicPrompt(_symbol(puzzle.target))),
    const SizedBox(height: 8),
    Text(copy.balanceLogicInstructions),
    const SizedBox(height: 12),
    for (final equation in puzzle.equations)
      _BalanceCard(
        equation: equation,
        solution: run.reviewing ? puzzle.weights : null,
      ),
    const SizedBox(height: 12),
    if (!run.reviewing)
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, weight) in puzzle.options.indexed)
            ChoiceMark(
              reviewing: run.reviewing,
              answer: index == puzzle.answerIndex,
              chosen: index == run.selected,
              child: OutlinedButton(
                onPressed: act == null ? null : () => act('$index'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(62, 49),
                ),
                child: Text(copy.balanceLogicUnits(weight)),
              ),
            ),
        ],
      ),
    if (run.reviewing) ...[
      ChoiceHeading(
        copy.balanceLogicExpected(
          _symbol(puzzle.target),
          copy.balanceLogicUnits(puzzle.weights[puzzle.target]),
        ),
      ),
      if (!run.correct) ...[
        const SizedBox(height: 8),
        Text(
          copy.balanceLogicAnswer(
            copy.balanceLogicUnits(puzzle.options[run.selected!]),
          ),
        ),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final (index, weight) in puzzle.weights.indexed)
            _MassTile(
              copy.balanceLogicSolvedWeight(_symbol(index), weight),
              calibrated: false,
            ),
        ],
      ),
    ],
  ];
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.equation, this.solution});

  final BalanceEquation equation;
  final List<int>? solution;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final total = solution;
    final left = [
      for (final (symbol, coefficient) in equation.coefficients.indexed)
        if (coefficient > 0)
          (label: _term(coefficient, symbol), calibrated: false),
      if (equation.units < 0)
        (label: copy.balanceLogicUnits(-equation.units), calibrated: true),
    ];
    final right = [
      for (final (symbol, coefficient) in equation.coefficients.indexed)
        if (coefficient < 0)
          (label: _term(-coefficient, symbol), calibrated: false),
      if (equation.units > 0)
        (label: copy.balanceLogicUnits(equation.units), calibrated: true),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              label: copy.balanceLogicEquation(
                left.map((term) => term.label).join(' + '),
                right.map((term) => term.label).join(' + '),
              ),
              excludeSemantics: true,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _pan(left)),
                      const SizedBox(width: 16),
                      Expanded(child: _pan(right)),
                    ],
                  ),
                  // The beam sways once and settles level, like a real scale.
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
                      end: 1,
                    ),
                    duration: const Duration(milliseconds: 700),
                    builder: (context, t, _) => CustomPaint(
                      size: const Size(double.infinity, 32),
                      painter: _Beam(
                        colors.outline,
                        sway: .12 * math.sin(t * math.pi * 3) * (1 - t),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (total != null) ...[
              const SizedBox(height: 5),
              Text(
                copy.balanceLogicVerified(copy.balanceLogicUnits(_sum(total))),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pan(List<({String label, bool calibrated})> contents) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 5,
    runSpacing: 5,
    children: [
      for (final item in contents)
        _MassTile(item.label, calibrated: item.calibrated),
    ],
  );

  int _sum(List<int> weights) => equation.coefficients.indexed.fold(
    equation.units < 0 ? -equation.units : 0,
    (sum, entry) => sum + (entry.$2 > 0 ? entry.$2 * weights[entry.$1] : 0),
  );
}

class _MassTile extends StatelessWidget {
  const _MassTile(this.text, {required this.calibrated});

  final String text;
  final bool calibrated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: calibrated ? colors.tertiaryContainer : colors.primaryContainer,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(
            color: calibrated
                ? colors.onTertiaryContainer
                : colors.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}

class _Beam extends CustomPainter {
  const _Beam(this.color, {this.sway = 0});

  final Color color;

  /// Beam tilt in radians (positive tips the right pan down).
  final double sway;

  static const _brass = [
    Color(0xfffde68a),
    Color(0xffd4a017),
    Color(0xff9a6b00),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    final half = size.width * .28;
    // Fulcrum: a solid brass wedge.
    final stand = Path()
      ..moveTo(center, 9)
      ..lineTo(center - 11, 30)
      ..lineTo(center + 11, 30)
      ..close();
    canvas.drawPath(
      stand,
      Paint()
        ..shader = const LinearGradient(
          colors: _brass,
        ).createShader(Rect.fromLTWH(center - 11, 9, 22, 21)),
    );
    canvas.save();
    canvas.translate(center, 9);
    canvas.rotate(sway);
    // Beam: a rounded brass bar with a highlight.
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(-half, -3, half * 2, 6),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      bar,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _brass,
        ).createShader(bar.outerRect),
    );
    canvas.drawCircle(Offset.zero, 4, Paint()..color = const Color(0xff7a5200));
    // Pans hang level from each end.
    for (final x in [-half, half]) {
      canvas.save();
      canvas.translate(x, 0);
      canvas.rotate(-sway);
      final strings = Paint()
        ..color = color
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset.zero, const Offset(-14, -6), strings);
      canvas.drawLine(Offset.zero, const Offset(14, -6), strings);
      final pan = Path()
        ..moveTo(-20, -7)
        ..quadraticBezierTo(0, -1, 20, -7)
        ..lineTo(18, -9)
        ..lineTo(-18, -9)
        ..close();
      canvas.drawPath(
        pan,
        Paint()
          ..shader = const LinearGradient(
            colors: _brass,
          ).createShader(const Rect.fromLTWH(-20, -9, 40, 8)),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Beam oldDelegate) =>
      oldDelegate.color != color || oldDelegate.sway != sway;
}

String _symbol(int index) => String.fromCharCode(65 + index);

String _term(int count, int index) =>
    count == 1 ? _symbol(index) : '$count × ${_symbol(index)}';
