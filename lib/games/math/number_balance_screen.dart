import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'number_balance_rules.dart';
import 'number_balance_session.dart';

class NumberBalanceScreen extends StatelessWidget {
  const NumberBalanceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberBalanceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberBalanceRun,
      NumberBalanceSession,
      NumberBalanceConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberBalanceTitle,
      introduction: copy.numberBalanceIntro,
      resultTitle: copy.numberBalanceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = NumberBalanceTier.values[index];
        return copy.numberBalanceScope(tier.rounds, tier.tiles, tier.factor);
      },
      practice: () => NumberBalanceRun(NumberBalanceDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeNumberBalance,
        latest: store.latestNumberBalance,
        start: (seed, tier) => store.startNumberBalance(
          seed: seed,
          tier: NumberBalanceTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveNumberBalance(session, action, activeMs: elapsed),
        saveTime: store.saveNumberBalanceTime,
        discard: store.discardNumberBalance,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  NumberBalanceRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final left = _tile(puzzle, run.left);
  final right = _tile(puzzle, run.right);
  VoidCallback? click(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(copy.numberBalancePrompt),
    const SizedBox(height: 9),
    _Scale(
      tilt: run.reviewing
          ? (run.rightTotal! - run.leftTotal!).sign.toDouble()
          : 0,
    ),
    const SizedBox(height: 9),
    _Pan(
      side: copy.numberBalanceLeftSide,
      expression: _expression(copy, puzzle.left, left),
      active: !run.reviewing && run.side == BalanceSide.left,
      choose: click(NumberBalanceRun.leftAction),
    ),
    const SizedBox(height: 7),
    _Pan(
      side: copy.numberBalanceRightSide,
      expression: _expression(copy, puzzle.right, right),
      active: !run.reviewing && run.side == BalanceSide.right,
      choose: click(NumberBalanceRun.rightAction),
    ),
    const SizedBox(height: 12),
    if (run.reviewing)
      _Review(run: run)
    else ...[
      Text(
        copy.numberBalancePickSide(
          run.side == BalanceSide.left
              ? copy.numberBalanceLeft
              : copy.numberBalanceRight,
        ),
      ),
      const SizedBox(height: 7),
      Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          for (final (index, value) in puzzle.tiles.indexed)
            _Tile(
              value: value,
              side: index == run.left
                  ? copy.numberBalanceLeft
                  : index == run.right
                  ? copy.numberBalanceRight
                  : null,
              choose: click(NumberBalanceRun.tileAction(index)),
            ),
        ],
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: click(NumberBalanceRun.clearAction),
        child: Text(copy.numberBalanceClear),
      ),
      FilledButton(
        onPressed: click(NumberBalanceRun.checkAction),
        child: Text(copy.numberBalanceCheck),
      ),
    ],
  ];
}

class _Scale extends StatelessWidget {
  const _Scale({required this.tilt});

  final double tilt;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: 71,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: tilt),
          duration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 230),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => CustomPaint(
            painter: _Beam(value, colors.primary, colors.outline),
          ),
        ),
      ),
    );
  }
}

class _Beam extends CustomPainter {
  const _Beam(this.tilt, this.line, this.frame);

  final double tilt;
  final Color line;
  final Color frame;

  @override
  void paint(Canvas canvas, Size size) {
    final midpoint = Offset(size.width / 2, 25);
    final width = (size.width / 2 - 22).clamp(24.0, 188.0);
    final left = midpoint.translate(-width, -9 * tilt);
    final right = midpoint.translate(width, 9 * tilt);
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final support = Paint()
      ..color = frame
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(midpoint, midpoint.translate(0, 35), support);
    canvas.drawLine(
      midpoint.translate(-17, 36),
      midpoint.translate(17, 36),
      support,
    );
    canvas.drawLine(left, right, stroke);
    canvas.drawCircle(midpoint, 4, Paint()..color = line);
    for (final endpoint in [left, right]) {
      canvas.drawLine(endpoint, endpoint.translate(0, 13), support);
      canvas.drawLine(
        endpoint.translate(-13, 15),
        endpoint.translate(13, 15),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_Beam previous) =>
      previous.tilt != tilt || previous.line != line || previous.frame != frame;
}

class _Pan extends StatelessWidget {
  const _Pan({
    required this.side,
    required this.expression,
    required this.active,
    required this.choose,
  });

  final String side;
  final String expression;
  final bool active;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = AppLocalizations.of(
      context,
    ).numberBalancePan(side, expression);
    return OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(50, 54),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        foregroundColor: active ? colors.onPrimaryContainer : colors.onSurface,
        disabledForegroundColor: active
            ? colors.onPrimaryContainer
            : colors.onSurface,
        backgroundColor: active
            ? colors.primaryContainer
            : colors.surfaceContainerLow,
        disabledBackgroundColor: active
            ? colors.primaryContainer
            : colors.surfaceContainerLow,
        side: BorderSide(
          color: active ? colors.primary : colors.outline,
          width: active ? 2 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Semantics(
        label: label,
        selected: active,
        excludeSemantics: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(side)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                expression,
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.side, required this.choose});

  final int value;
  final String? side;
  final VoidCallback? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final selected = side != null;
    return OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(54, 49),
        backgroundColor: selected
            ? colors.secondaryContainer
            : colors.surfaceContainerLowest,
        disabledForegroundColor: colors.onSecondaryContainer,
      ),
      child: Semantics(
        label: selected
            ? copy.numberBalanceUsed(value, side!)
            : copy.numberBalanceTile(value),
        excludeSemantics: true,
        child: Text('$value'),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.run});

  final NumberBalanceRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final solution = puzzle.solution;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.numberBalanceTotals(run.leftTotal!, run.rightTotal!)),
        if (!run.correct) ...[
          const SizedBox(height: 7),
          Text(
            copy.numberBalanceAnswer(
              puzzle.tiles[solution.left],
              puzzle.tiles[solution.right],
              puzzle.left.valueFor(puzzle.tiles[solution.left]),
            ),
          ),
        ],
      ],
    );
  }
}

int? _tile(NumberBalancePuzzle puzzle, int? index) =>
    index == null ? null : puzzle.tiles[index];

String _expression(AppLocalizations copy, BalanceExpression cue, int? value) {
  final operation = cue.coefficient > 0 ? '+' : '−';
  final factor = cue.coefficient.abs();
  final slot = value?.toString() ?? copy.numberBalanceBlank;
  return '${cue.base} $operation ${factor == 1 ? '' : '$factor × '}$slot';
}
